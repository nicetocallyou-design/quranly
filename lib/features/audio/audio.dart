import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../data/quran_repository.dart';

/// Reciters published per verse by the Islamic Network CDN, with the bitrates it offers.
const reciters = <String, ({String name, int high, int low})>{
  'ar.alafasy': (name: 'Mishary Rashid Alafasy', high: 128, low: 64),
  'ar.abdulbasitmurattal': (name: 'Abdul Basit (Murattal)', high: 192, low: 64),
  'ar.husary': (name: 'Mahmoud Khalil Al-Husary', high: 128, low: 64),
  'ar.abdurrahmaansudais': (name: 'Abdurrahman As-Sudais', high: 192, low: 64),
  'ar.minshawi': (name: 'Muhammad Siddiq Al-Minshawi', high: 128, low: 128),
};

/// Verse audio is addressed by the verse's position 1..6236, so audio and text cannot drift apart.
String ayahUrl(String reciter, bool high, int index) {
  final r = reciters[reciter]!;
  return 'https://cdn.islamic.network/quran/audio/${high ? r.high : r.low}/$reciter/${index + 1}.mp3';
}

enum Repeat { off, ayah, surah }

class AudioController extends ChangeNotifier {
  AudioController(this._quran, this._settings) {
    player.currentIndexStream.listen((_) => _savePosition());
    player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace s) {
      error = true;
      notifyListeners();
    });
  }
  final Quran _quran;
  final AppSettings _settings;
  final player = AudioPlayer();
  int? surah;
  int _from = 0;
  Repeat repeat = Repeat.off;
  bool error = false;
  double? downloadProgress;
  int? downloadingSurah;

  int? get ayahIndex => surah == null ? null : _quran.surahs[surah! - 1].first + _from + (player.currentIndex ?? 0);

  Future<Directory> _dir([String? reciter]) async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/audio${reciter == null ? '' : '/$reciter-${_settings.get<bool>('highQuality') ? 'high' : 'low'}'}');
    return d.create(recursive: true);
  }

  Future<void> play(int surahNumber, [int fromAyah = 1]) async {
    final reciter = _settings.get<String>('qari');
    final high = _settings.get<bool>('highQuality');
    final s = _quran.surahs[surahNumber - 1];
    final dir = await _dir(reciter);
    surah = surahNumber;
    _from = 0;
    error = false;
    notifyListeners();
    final items = [
      for (var n = 1; n <= s.count; n++)
        AudioSource.uri(
          File('${dir.path}/${s.first + n}.mp3').existsSync() ? Uri.file('${dir.path}/${s.first + n}.mp3') : Uri.parse(ayahUrl(reciter, high, s.first + n - 1)),
          tag: MediaItem(id: '$reciter:${s.first + n}', title: '${s.latin} ${s.number}:$n', artist: reciters[reciter]!.name, album: 'QURANLY'),
        ),
    ];
    try {
      await player.setAudioSource(ConcatenatingAudioSource(children: items), initialIndex: fromAyah - 1, initialPosition: Duration.zero);
      await player.setSpeed(_settings.num_('speed'));
      await player.setLoopMode(_loopMode);
      player.play();
    } catch (_) {
      error = true;
      notifyListeners();
    }
  }

  LoopMode get _loopMode => switch (repeat) { Repeat.off => LoopMode.off, Repeat.ayah => LoopMode.one, Repeat.surah => LoopMode.all };

  Future<void> cycleRepeat() async {
    repeat = Repeat.values[(repeat.index + 1) % Repeat.values.length];
    await player.setLoopMode(_loopMode);
    notifyListeners();
  }

  Future<void> setSpeed(double v) async {
    await _settings.set('speed', v);
    await player.setSpeed(v);
    notifyListeners();
  }

  Future<void> close() async {
    await player.stop();
    surah = null;
    notifyListeners();
  }

  void _savePosition() {
    final i = ayahIndex;
    if (i != null && player.currentIndex != null) _settings.set('audioAyah', i);
  }

  Future<bool> isDownloaded(int surahNumber) async {
    final s = _quran.surahs[surahNumber - 1];
    final dir = await _dir(_settings.get<String>('qari'));
    return List.generate(s.count, (n) => File('${dir.path}/${s.first + n + 1}.mp3')).every((f) => f.existsSync());
  }

  /// Downloads each verse to a temporary name and only keeps complete audio responses.
  Future<bool> download(int surahNumber) async {
    if (downloadingSurah != null) return false;
    final reciter = _settings.get<String>('qari');
    final high = _settings.get<bool>('highQuality');
    final s = _quran.surahs[surahNumber - 1];
    final dir = await _dir(reciter);
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    downloadingSurah = surahNumber;
    downloadProgress = 0;
    notifyListeners();
    try {
      for (var n = 0; n < s.count; n++) {
        final file = File('${dir.path}/${s.first + n + 1}.mp3');
        if (!file.existsSync()) {
          final res = await (await http.getUrl(Uri.parse(ayahUrl(reciter, high, s.first + n)))).close();
          if (res.statusCode != 200 || res.headers.contentType?.primaryType != 'audio') throw const HttpException('not audio');
          final part = File('${file.path}.part');
          await res.pipe(part.openWrite());
          if (res.contentLength > 0 && part.lengthSync() != res.contentLength) throw const HttpException('truncated');
          await part.rename(file.path);
        }
        downloadProgress = (n + 1) / s.count;
        notifyListeners();
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      http.close(force: true);
      downloadingSurah = null;
      downloadProgress = null;
      notifyListeners();
    }
  }

  /// Continues from the verse that was last being recited.
  Future<void> resume() async {
    final i = _settings.get<int?>('audioAyah');
    final a = _quran.ayahs[i ?? _settings.get<int>('lastAyah')];
    await play(a.surah, a.number);
  }

  /// Surah numbers with files on disk for the current reciter and quality, with their size in bytes.
  Future<Map<int, int>> downloadedSizes() async {
    final dir = await _dir(_settings.get<String>('qari'));
    final sizes = <int, int>{};
    for (final f in dir.listSync().whereType<File>()) {
      final n = int.tryParse(f.uri.pathSegments.last.replaceAll('.mp3', ''));
      if (n == null || !f.path.endsWith('.mp3')) continue;
      final surah = _quran.ayahs[n - 1].surah;
      sizes[surah] = (sizes[surah] ?? 0) + f.lengthSync();
    }
    return sizes;
  }

  Future<void> deleteSurah(int surahNumber) async {
    if (surah == surahNumber) await close();
    final s = _quran.surahs[surahNumber - 1];
    final dir = await _dir(_settings.get<String>('qari'));
    for (var n = 1; n <= s.count; n++) {
      final f = File('${dir.path}/${s.first + n}.mp3');
      if (f.existsSync()) await f.delete();
    }
    notifyListeners();
  }

  Future<void> clearDownloads() async {
    await close();
    final d = await _dir();
    if (d.existsSync()) await d.delete(recursive: true);
    notifyListeners();
  }
}

final audioProvider = ChangeNotifierProvider<AudioController>((ref) => AudioController(ref.watch(quranProvider), ref.read(settingsProvider)));

/// Index of the verse being recited, for highlighting.
final playingAyahProvider = StreamProvider<int?>((ref) {
  final a = ref.watch(audioProvider);
  return a.player.currentIndexStream.map((_) => a.ayahIndex);
});
