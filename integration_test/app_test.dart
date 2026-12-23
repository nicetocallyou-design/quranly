import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:quranly/core/native.dart';
import 'package:quranly/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The home screen has a one-second clock, so pumpAndSettle would never return.
  Future<void> wait(WidgetTester tester, [int ms = 1200]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('onboarding, navigation, reader, themes, languages, adhan', (tester) async {
    await app.main();
    await wait(tester, 4000);
    await tester.tap(find.byKey(const Key('skip')));
    await wait(tester);
    expect(find.text("Assalamu'alaikum"), findsOneWidget);
    await wait(tester, 3000);

    await tester.tap(find.text('Mulai membaca'));
    await wait(tester, 3000);
    expect(find.text('Al-Fatihah'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await wait(tester);

    for (final tab in ["Al-Qur'an", 'Perjalanan', 'Amal', 'Profil']) {
      await tester.tap(find.text(tab).last);
      await wait(tester, 2500);
      expect(tester.takeException(), isNull, reason: tab);
    }

    await tester.scrollUntilVisible(find.text('Unduhan audio'), 250, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Unduhan audio'));
    await wait(tester, 800);
    await tester.tap(find.text('Unduhan audio'));
    await wait(tester, 2000);
    expect(find.textContaining('Al-Fatihah'), findsWidgets);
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
    await tester.tap(find.text('Home'));
    await wait(tester, 3000);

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
