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
import '../audio/audio.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final q = ref.watch(quranProvider);
    final store = ref.watch(storeProvider);
    final plan = ref.watch(planProvider);
    final today = ref.watch(todayProvider);
    final last = s.get<int>('lastAyah');
    final current = plan.target.isEmpty ? null : q.ayahs[plan.target.positions.first % q.ayahs.length].juz;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.greeting, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(DateFormat.yMMMMEEEEd(context.lang).format(today)),
            _Hijri(today: today),
          ]),
        ),
        const QuranlySymbol(size: 52),
      ]),
      const SizedBox(height: 16),
      const _NextPrayer(),
      const SizedBox(height: 4),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t.todayTarget, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
              if (current != null) Text(t.currentJuz(current), style: TextStyle(color: theme.colorScheme.secondary, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            Text(plan.finished ? t.allDone : plan.target.isEmpty ? t.completed : t.range(q.label(plan.target.positions.first % q.ayahs.length), q.label(plan.target.positions.last % q.ayahs.length))),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: plan.target.isEmpty ? 1 : plan.target.positions.where(store.reads.containsKey).length / plan.target.positions.length,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 14),
            JuzGrid(done: completedJuz(q, store.reads, 0), current: current),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.push('/read/${store.reads.isEmpty && last == 0 && !plan.target.isEmpty ? plan.target.positions.first % q.ayahs.length : last}'),
              icon: const Icon(Icons.menu_book),
              label: Text(last == 0 ? t.startReading : '${t.continueReading} · ${q.label(last)}', overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ActionChip(avatar: const Icon(Icons.menu_book_outlined), label: Text(t.quran), onPressed: () => context.go('/quran')),
        ActionChip(avatar: const Icon(Icons.headphones_outlined), label: Text(t.murottal), onPressed: () => ref.read(audioProvider).resume()),
        ActionChip(avatar: const Icon(Icons.notifications_active_outlined), label: Text(t.adhanSettings), onPressed: () => context.push('/adhan')),
        ActionChip(avatar: const Icon(Icons.nightlight_outlined), label: Text(t.ramadan), onPressed: () => context.push('/ramadan')),
      ]),
      SectionTitle(t.todaySchedule, trailing: TextButton(onPressed: () => context.push('/prayer'), child: Text(t.prayerTimes))),
      const PrayerList(),
      SectionTitle(t.dailyChecklist),
      const PrayerChecklist(),
    ]);
  }
}

class _Hijri extends StatelessWidget {
  const _Hijri({required this.today});
  final DateTime today;
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Native.hijri(today),
        builder: (context, snap) {
          final h = snap.data;
          return Text(h == null ? '' : '${h.day} ${hijriMonths[context.lang]![h.month - 1]} ${h.year} H', style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600));
        },
      );
}

class _NextPrayer extends ConsumerWidget {
  const _NextPrayer();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final next = nextPrayer(ref.watch(prayerTimesProvider).value ?? const [], now);
    return Material(
      color: Brand.deep,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/prayer'),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Brand.ivory),
            child: next == null
                ? Text(s.hasLocation ? '…' : t.noLocation)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${t.nextPrayer} · ${s.get<String?>('place') ?? ''}', style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 6),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Expanded(child: Text(prayerName(t, next.key), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700))),
                      Text(clock(next.time), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w500, color: Brand.gold)),
                    ]),
                    Text(t.inTime(countdown(next.time.difference(now))), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
          ),
        ),
      ),
    );
  }
}

class PrayerList extends ConsumerWidget {
  const PrayerList({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final times = ref.watch(prayerTimesProvider).value;
    if (times == null || times.isEmpty) {
      return Card(child: ListTile(title: Text(t.noLocation), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/prayer')));
    }
    final next = nextPrayer(times, ref.watch(clockProvider).value ?? DateTime.now());
    return Card(
      child: Column(children: [
        for (final k in ['imsak', 'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'])
          ListTile(
            dense: true,
            selected: next != null && times.first[k] == next.time,
            selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
            title: Text(prayerName(t, k)),
            trailing: Text(clock(times.first[k]!), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}

class PrayerChecklist extends ConsumerWidget {
  const PrayerChecklist({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final today = ref.watch(todayProvider);
    return FutureBuilder(
      future: store.checks(today),
      builder: (context, snap) => Wrap(spacing: 8, children: [
        for (final k in prayerKeys)
          FilterChip(label: Text(prayerName(context.t, k)), selected: snap.data?.contains(k) ?? false, onSelected: (v) => store.setCheck(today, k, v)),
      ]),
    );
  }
}
