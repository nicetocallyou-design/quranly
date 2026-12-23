import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/app.dart';
import 'core/common.dart';
import 'core/native.dart';
import 'core/settings.dart';
import 'data/quran_repository.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Native.init();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'quranly.audio',
    androidNotificationChannelName: 'Murottal',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'drawable/ic_stat_quranly',
  );
  final prefs = await SharedPreferences.getInstance();
  final quran = Quran.parse(await rootBundle.loadString('assets/quran/quran.json'));
  final store = await Store.open();
  final settings = AppSettings(prefs);
  await settings.syncNative();
  runApp(ProviderScope(overrides: [
    quranProvider.overrideWithValue(quran),
    settingsProvider.overrideWith((ref) => settings),
    storeProvider.overrideWith((ref) => store),
  ], child: const QuranlyApp()));
}
