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
      const _ReadingCard(),
      Row(children: [
        for (final (i, a) in [
          (Icons.notifications_active_rounded, t.adhan, () => context.push('/adhan')),
          (Icons.headphones_rounded, t.murottal, () => ref.read(audioProvider).resume()),
          (Icons.touch_app_rounded, t.tasbih, () => context.push('/amal/dhikr')),
          (Icons.nightlight_round, t.ramadan, () => context.push('/ramadan')),
        ].indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: ActionTile(icon: a.$1, label: a.$2, onTap: a.$3)),
        ],
      ]),
      SectionTitle(t.todayPrayers),
      const PrayerChecklist(),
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
    final start = store.reads.isEmpty && last == 0 && first != null ? first : last;
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.todayTarget, style: theme.textTheme.bodySmall),
        Text(plan.finished ? t.allDone : first == null ? t.completed : t.currentJuz(q.ayahs[first].juz), style: theme.textTheme.headlineSmall),
        if (first != null) Text(t.range(q.label(first), q.label(plan.target.positions.last % n)), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 14),
        LinearProgressIndicator(value: total == 0 ? 1 : read / total, minHeight: 8, borderRadius: BorderRadius.circular(4), color: theme.colorScheme.secondary),
        if (total > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t.versesProgress(read, total), style: theme.textTheme.bodySmall)),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => context.push('/read/$start'), child: Text(last == 0 ? t.startReading : t.continueReading)),
        if (last != 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text(q.label(last), textAlign: TextAlign.center, style: theme.textTheme.bodySmall)),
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
