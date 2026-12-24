import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/quran_repository.dart';
import '../data/store.dart';
import '../domain/journey.dart';
import '../localization/gen/app_localizations.dart';
import 'native.dart';
import 'settings.dart';

export '../localization/gen/app_localizations.dart';

extension L10n on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
  String get lang => Localizations.localeOf(this).languageCode;
  void toast(String m) => ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(m)));
}

final quranProvider = Provider<Quran>((ref) => throw UnimplementedError('overridden in main'));

/// Emits now, then every second. Drives countdowns.
final clockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

final todayProvider = Provider<DateTime>((ref) {
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final hijriProvider = FutureProvider<({int day, int month, int year})?>((ref) {
  ref.watch(settingsProvider.select((s) => s.nativeRevision));
  return Native.hijri(ref.watch(todayProvider));
});

final ramadanProvider = Provider<bool>((ref) => ref.watch(hijriProvider).value?.month == 9);

/// The reading sessions in effect today: Tarawih only exists in Ramadan.
final sessionsProvider = Provider<List<String>>((ref) {
  final chosen = ref.watch(settingsProvider).sessions;
  if (ref.watch(ramadanProvider)) return chosen;
  return {for (final k in chosen) k == 'tarawih' ? 'isha' : k}.toList();
});

final planProvider = Provider<Plan>((ref) {
  final s = ref.watch(settingsProvider);
  return buildPlan(ref.watch(quranProvider),
      read: ref.watch(storeProvider).reads,
      start: s.startDate,
      today: ref.watch(todayProvider),
      khatam: s.get<int>('khatam'),
      days: s.get<int>('days'),
      sessionCount: ref.watch(sessionsProvider).length);
});

/// Today's and tomorrow's prayer times, recalculated by native code when settings or the date change.
final prayerTimesProvider = FutureProvider<List<Map<String, DateTime>>>((ref) async {
  // Deliberately narrow: reading position and theme changes must not reschedule alarms.
  ref.watch(settingsProvider.select((s) => s.nativeRevision));
  final s = ref.read(settingsProvider);
  final today = ref.watch(todayProvider);
  if (!s.hasLocation) return const [];
  final a = await Native.times(today), b = await Native.times(addDays(today, 1));
  return [if (a != null) a, if (b != null) b];
});

({String key, DateTime time})? nextPrayer(List<Map<String, DateTime>> times, DateTime now) {
  for (final day in times) {
    for (final k in prayerKeys) {
      final t = day[k];
      if (t != null && t.isAfter(now)) return (key: k, time: t);
    }
  }
  return null;
}

String prayerName(AppLocalizations t, String key) => switch (key) {
      'fajr' => t.fajr,
      'sunrise' => t.sunrise,
      'dhuhr' => t.dhuhr,
      'asr' => t.asr,
      'maghrib' => t.maghrib,
      'isha' => t.isha,
      'imsak' => t.imsak,
      'tarawih' => t.tarawih,
      _ => key,
    };

String countdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

String clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const hijriMonths = {
  'id': ['Muharram', 'Safar', 'Rabiul Awal', 'Rabiul Akhir', 'Jumadil Awal', 'Jumadil Akhir', 'Rajab', "Sya'ban", 'Ramadan', 'Syawal', 'Zulkaidah', 'Zulhijah'],
  'en': ['Muharram', 'Safar', "Rabi' al-Awwal", "Rabi' al-Thani", 'Jumada al-Ula', 'Jumada al-Akhirah', 'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhu al-Qa'dah", 'Dhu al-Hijjah'],
};

/// Rows of the home widgets; refreshed whenever the plan or language changes.
Future<void> pushWidgetData(AppLocalizations t, Quran q, Plan plan, int lastAyah) => Native.widgetData({
      'progress': t.khatamPercent(plan.percent.round()),
      'juz': plan.target.isEmpty ? t.allDone : t.currentJuz(q.ayahs[plan.target.positions.first % q.ayahs.length].juz),
      'target': plan.target.isEmpty ? '' : t.range(q.label(plan.target.positions.first % q.ayahs.length), q.label(plan.target.positions.last % q.ayahs.length)),
      'continue': q.label(lastAyah),
      'continueTitle': t.continueReading,
      'todayTitle': t.todayTarget,
      'journeyTitle': t.journey,
    });
