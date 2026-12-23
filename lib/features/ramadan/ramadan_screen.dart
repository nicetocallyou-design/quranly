import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';
import '../../domain/journey.dart';
import '../amal/amal_screen.dart';

/// Gregorian dates of the current Ramadan, or of the next one.
Future<List<DateTime>> ramadanDays(DateTime today) async {
  final h = await Native.hijri(today);
  if (h == null) return const [];
  var d = h.month == 9 ? addDays(today, 1 - h.day) : today;
  if (h.month != 9) {
    for (var i = 0; i < 390; i++) {
      d = addDays(today, i);
      if ((await Native.hijri(d))?.month == 9) break;
    }
  }
  final out = <DateTime>[];
  while ((await Native.hijri(d))?.month == 9 && out.length < 30) {
    out.add(d);
    d = addDays(d, 1);
  }
  return out;
}

// Cached per day: the screen rebuilds every second for its countdowns.
final _ramadanDaysProvider = FutureProvider<List<DateTime>>((ref) {
  ref.watch(settingsProvider.select((s) => s.nativeRevision));
  return ramadanDays(ref.watch(todayProvider));
});

class RamadanScreen extends ConsumerWidget {
  const RamadanScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final times = ref.watch(prayerTimesProvider).value ?? const [];
    final store = ref.watch(storeProvider);
    final plan = ref.watch(planProvider);
    DateTime? upcoming(String k) => times.map((d) => d[k]).whereType<DateTime>().where((x) => x.isAfter(now)).firstOrNull;
    final imsak = upcoming('imsak'), maghrib = upcoming('maghrib');
    final checklist = {'fasting': t.fasting, 'tarawih': t.tarawih, 'r_quran': t.quranItem, 'r_charity': t.charityItem};

    return Scaffold(
      appBar: AppBar(title: Text(t.ramadan)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Material(
          color: Brand.deep,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Brand.ivory, fontSize: 20, fontWeight: FontWeight.w700),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (imsak == null) Text(t.noLocation),
                if (imsak != null) Text(t.imsakIn(countdown(imsak.difference(now)))),
                if (maghrib != null) Text(t.iftarIn(countdown(maghrib.difference(now)))),
                const SizedBox(height: 8),
                Text(t.khatamIn(plan.daysLeft), style: const TextStyle(fontSize: 14, color: Brand.gold)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () => context.go('/journey'), icon: const Icon(Icons.route), label: Text(t.journey)),
        SectionTitle(t.ramadanChecklist),
        FutureBuilder<Set<String>>(
          future: store.checks(today),
          builder: (_, snap) => Card(
            child: Column(children: [
              for (final e in checklist.entries) CheckboxListTile(title: Text(e.value), value: snap.data?.contains(e.key) ?? false, onChanged: (v) => store.setCheck(today, e.key, v ?? false)),
            ]),
          ),
        ),
        SectionTitle(t.ramadanCalendar),
        Builder(
          builder: (context) {
            final days = ref.watch(_ramadanDaysProvider).value ?? const <DateTime>[];
            if (days.isEmpty) return const Center(child: CircularProgressIndicator());
            final current = days.any((d) => daysBetween(d, today) == 0);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!current) Text(t.notRamadan),
              Card(
                child: Column(children: [
                  for (var i = 0; i < days.length; i++)
                    ListTile(dense: true, selected: daysBetween(days[i], today) == 0, leading: Text('${i + 1}'), title: Text(DateFormat.yMMMMEEEEd(context.lang).format(days[i]))),
                ]),
              ),
            ]);
          },
        ),
        SectionTitle(t.ramadanReflection),
        const JournalView(kinds: ['ramadan'], embedded: true),
      ]),
    );
  }
}
