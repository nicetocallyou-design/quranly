import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:quranly/core/native.dart';
import 'package:quranly/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The home screen has a one-second clock, so pumpAndSettle would never return.
  Future<void> wait(WidgetTester tester, [int ms = 1200]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('onboarding, navigation, reader, themes, languages, adhan', (tester) async {
    Future<void> shot(String name) async {
      await wait(tester, 800);
      await binding.takeScreenshot(name);
    }

    Future<void> tap(Finder f, [int ms = 1500]) async {
      await tester.ensureVisible(f);
      await wait(tester, 500);
      await tester.tap(f);
      await wait(tester, ms);
    }

    Future<void> back() => tap(find.byType(BackButton));

    // Slow the 2.8 s launch animation down so screenshots can catch its stages.
    timeDilation = 8;
    await app.main();
    await tester.pump();
    await binding.convertFlutterSurfaceToImage();
    for (final (i, ms) in [2000, 4000, 5000].indexed) {
      await wait(tester, ms);
      await binding.takeScreenshot('00-splash-${i + 1}');
    }
    timeDilation = 1;
    await wait(tester, 4000);
    await shot('01-onboarding-welcome');
    await tap(find.byKey(const Key('continue')));
    await tap(find.text('Pilih kota'));
    await tester.enterText(find.byKey(const Key('citySearch')), 'Makassar');
    await tester.pump(const Duration(milliseconds: 500));
    await tap(find.text('Kota Makassar'), 2500);
    await shot('02-onboarding-location');
    await tap(find.byKey(const Key('continue')));
    await shot('03-onboarding-adhan');
    await tap(find.byKey(const Key('continue')));
    await shot('04-onboarding-goal');
    await tap(find.byKey(const Key('continue')), 3000);
    expect(find.text("Assalamu'alaikum"), findsOneWidget);
    // The mosque photo is downloaded, so give it time to arrive.
    for (var i = 0; i < 40 && find.byKey(const Key('heroPhoto')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot('05-home');
    expect(find.textContaining('menuju Ramadan'), findsOneWidget);

    await tap(find.text('Mulai membaca'), 3000);
    expect(find.text('Al-Fatihah'), findsWidgets);
    await shot('06-reader');
    await tap(find.byTooltip('Tampilan bacaan'));
    await shot('07-reader-settings');
    await tester.tapAt(const Offset(20, 60));
    await wait(tester);
    await back();

    for (final tab in ["Al-Qur'an", 'Target', 'Amal', 'Lainnya']) {
      await tester.tap(find.text(tab).last);
      await wait(tester, 2500);
      expect(tester.takeException(), isNull, reason: tab);
      await shot('10-tab-${tab.replaceAll("'", '')}');
    }

    await tap(find.text('Amal').last);
    await tap(find.text('Zikir'));
    await shot('11-dhikr');
    await tap(find.text('Zikir pagi'));
    await shot('11-dzikir-pagi');
    await back();
    await back();
    await tap(find.text('Beranda').last);
    await tap(find.text('Kiblat'), 3000);
    expect(find.textContaining('dari utara'), findsOneWidget);
    await shot('19-qibla');
    await back();
    // The end of the first session closes it from inside the reader.
    await tap(find.text('Target').last);
    await tap(find.text('Setelah Subuh'), 2000);
    // The first session runs into Al-Baqarah: move to the next surah, then find the end mark.
    await tester.scrollUntilVisible(find.text('Berikutnya'), 400, scrollable: find.byType(Scrollable).first);
    await tap(find.text('Berikutnya'), 2000);
    await tester.scrollUntilVisible(find.text('Selesai, tandai sudah dibaca'), 600, scrollable: find.byType(Scrollable).first, maxScrolls: 80);
    await wait(tester, 800);
    await shot('20-session-end');
    await tap(find.text('Selesai, tandai sudah dibaca'));
    expect(find.text('Bacaan dicatat'), findsWidgets);
    await shot('21-session-done');
    await back();
    await wait(tester, 4000);
    await tap(find.text('Beranda').last);
    expect(find.text('Lanjutkan target'), findsOneWidget);
    await shot('22-home-progress');
    await tap(find.text('Lainnya').last);

    await tap(find.text('Pengaturan azan'), 2500);
    await shot('12-adhan');
    await tap(find.text('Subuh').first);
    await shot('13-adhan-sound');
    await tester.tapAt(const Offset(20, 60));
    await wait(tester);
    await back();
    await tap(find.text('Waktu shalat'), 2500);
    await shot('14-prayer');
    await back();

    await tester.scrollUntilVisible(find.text("Al-Qur'an dan audio"), 250, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text("Al-Qur'an dan audio"));
    await wait(tester, 800);
    await tester.tap(find.text("Al-Qur'an dan audio"));
    await wait(tester, 2000);
    await tester.scrollUntilVisible(find.text('Unduhan audio'), 250, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Unduhan audio'));
    await wait(tester, 800);
    await tester.tap(find.text('Unduhan audio'));
    await wait(tester, 2000);
    expect(find.textContaining('Al-Fatihah'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await wait(tester);
    await tester.tap(find.byType(BackButton));
    await wait(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('theme-dark')), -250, scrollable: find.byType(Scrollable).last);

    await tester.ensureVisible(find.byKey(const Key('theme-dark')));
    await wait(tester, 800);
    await tester.tap(find.byKey(const Key('theme-dark')));
    await wait(tester);
    await tester.tap(find.byKey(const Key('lang-en')));
    await wait(tester, 2000);
    expect(find.text('Light'), findsOneWidget); // the chip beside the one just tapped, now in English
    await shot('15-more-dark');
    await tap(find.text('Home'), 3000);
    await shot('16-home-dark');
    await tap(find.text('Goal').last, 2000);
    await shot('17-goal-dark');
    await tap(find.text('Home').last, 2000);
    await tap(find.text("Continue today's reading"), 3000);
    await shot('18-reader-dark');
    await back();

    // Native scheduling: location + switch on -> alarms exist; all off -> none.
    final base = <String, Object?>{'lang': 'en', 'lat': -5.1477, 'lng': 119.4327, 'place': 'Makassar', 'method': 'KEMENAG', 'adhanOn': true, 'prayerNotif': true};
    await Native.configure(base);
    expect(await Native.scheduledCount(), greaterThan(25));
    expect((await Native.times(DateTime.now()))!.length, 7);
    await Native.configure({...base, 'adhanOn': false, 'prayerNotif': false});
    expect(await Native.scheduledCount(), 0);
    await Native.configure(base);

    // AlarmManager -> receiver -> foreground service -> audio.
    await Native.testAlarm(5);
    var playing = false;
    for (var i = 0; i < 30 && !playing; i++) {
      await wait(tester, 1000);
      playing = await Native.isAdhanPlaying();
    }
    expect(playing, isTrue, reason: 'adhan did not start from an exact alarm');
    await Native.stopAdhan();
    await wait(tester);
    expect(await Native.isAdhanPlaying(), isFalse);
  });
}
