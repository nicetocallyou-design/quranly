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
import '../audio/audio.dart';
import '../prayer_times/prayer_widgets.dart';
import '../ramadan/ramadan_countdown.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    return ListView(padding: pagePadding, children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.greeting, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(DateFormat.MMMMEEEEd(context.lang).format(today), style: theme.textTheme.bodySmall),
            _Hijri(today: today),
          ]),
        ),
        const QuranlySymbol(size: 48),
      ]),
      const SizedBox(height: 16),
      const PrayerHero(),
      const SizedBox(height: 12),
      const RamadanCountdownCard(),
      const _ReadingCard(),
      if (!ref.watch(settingsProvider).get<bool>('adhanOn'))
        Card(
          color: theme.colorScheme.secondaryContainer,
          child: ListTile(
            leading: const Icon(Icons.notifications_off_rounded),
            title: Text(t.adhanOffTitle),
            trailing: TextButton(onPressed: () => context.push('/adhan'), child: Text(t.enable)),
          ),
        ),
      Row(children: [
        for (final (i, a) in [
          (Icons.notifications_active_rounded, t.adhan, () => context.push('/adhan')),
          (Icons.headphones_rounded, t.murottal, () => ref.read(audioProvider).resume()),
          (Icons.touch_app_rounded, t.dhikr, () => context.push('/amal/dhikr')),
          // Ramadan tools take this spot only during Ramadan; they stay reachable under "More".
          if (ref.watch(ramadanProvider)) (Icons.nightlight_round, t.ramadan, () => context.push('/ramadan')) else (Icons.explore_rounded, t.qibla, () => context.push('/qibla')),
        ].indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: ActionTile(icon: a.$1, label: a.$2, onTap: a.$3)),
        ],
      ]),
    ]);
  }
}

/// Today's portion with one obvious next step.
class _ReadingCard extends ConsumerWidget {
  const _ReadingCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final q = ref.watch(quranProvider);
    final store = ref.watch(storeProvider);
    final plan = ref.watch(planProvider);
    final last = s.get<int>('lastAyah');
    final n = q.ayahs.length;
    final first = plan.target.isEmpty ? null : plan.target.positions.first % n;
    final total = plan.target.positions.length;
    final read = plan.target.positions.where(store.reads.containsKey).length;
    // Where today's target continues: never wherever free reading happened to stop.
    final unread = [for (final p in plan.target.positions) if (!store.reads.containsKey(p)) p];
    final remembered = s.get<int>('targetAyah');
    final next = unread.isEmpty ? null : unread.firstWhere((p) => p % n == remembered, orElse: () => unread.first) % n;
    final started = next != null && (read > 0 || next != first);
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.todayTarget, style: theme.textTheme.bodySmall),
        Text(plan.finished ? t.allDone : unread.isEmpty || first == null ? t.completed : t.currentJuz(q.ayahs[first].juz), style: theme.textTheme.headlineSmall),
        if (first != null) Text(t.range(q.label(first), q.label(plan.target.positions.last % n)), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 14),
        LinearProgressIndicator(value: total == 0 ? 1 : read / total, minHeight: 8, borderRadius: BorderRadius.circular(4), color: theme.colorScheme.secondary),
        if (total > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t.versesProgress(read, total), style: theme.textTheme.bodySmall)),
        const SizedBox(height: 16),
        if (next != null) FilledButton(onPressed: () => context.push('/read/$next?target=1'), child: Text(started ? t.continueTarget : t.startReading)),
        if (last != 0 && last != next)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton(onPressed: () => context.push('/read/$last'), child: Text(t.lastRead(q.label(last)), textAlign: TextAlign.center)),
          ),
      ]),
    );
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
          return Text(h == null ? '' : '${h.day} ${hijriMonths[context.lang]![h.month - 1]} ${h.year} H',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w700));
        },
      );
}
