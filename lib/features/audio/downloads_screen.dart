import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import 'audio.dart';
import 'player_bar.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    final a = ref.watch(audioProvider);
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.downloads)),
      bottomNavigationBar: const SafeArea(child: PlayerBar()),
      body: FutureBuilder<Map<int, int>>(
        future: a.downloadedSizes(),
        builder: (context, snap) {
          final sizes = snap.data ?? const <int, int>{};
          return ListView.builder(
            itemCount: q.surahs.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return ListTile(title: Text(reciters[s.get<String>('qari')]!.name), subtitle: Text(s.get<bool>('highQuality') ? t.high : t.low));
              final surah = q.surahs[i - 1];
              final size = sizes[surah.number];
              final busy = a.downloadingSurah == surah.number;
              return ListTile(
                title: Text('${surah.number}. ${surah.latin}'),
                subtitle: busy
                    ? LinearProgressIndicator(value: a.downloadProgress)
                    : Text(size == null ? t.verses(surah.count) : '${(size / 1048576).toStringAsFixed(1)} MB'),
                onTap: () => a.play(surah.number),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: t.downloadSurah,
                    icon: const Icon(Icons.download),
                    onPressed: a.downloadingSurah != null
                        ? null
                        : () async {
                            final ok = await a.download(surah.number);
                            if (context.mounted && !ok) context.toast(context.t.audioError);
                          },
                  ),
                  if (size != null) IconButton(tooltip: t.delete, icon: const Icon(Icons.delete_outline), onPressed: () => a.deleteSurah(surah.number)),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
