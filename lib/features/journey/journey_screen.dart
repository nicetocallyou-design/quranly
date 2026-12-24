import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';
import '../../domain/journey.dart';

class JourneyScreen extends ConsumerWidget {
  const JourneyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final q = ref.watch(quranProvider);
    final s = ref.watch(settingsProvider);
    final store = ref.watch(storeProvider);
    final plan = ref.watch(planProvider);
    final today = ref.watch(todayProvider);
    final n = q.ayahs.length;
    final khatam = s.get<int>('khatam');
    final cycle = List.generate(khatam, (c) => c).firstWhere((c) => completedJuz(q, store.reads, c).length < 30, orElse: () => khatam - 1);
    final done = completedJuz(q, store.reads, cycle);
    final streak = streaks(store.reads.values, today);
    final date = DateFormat.yMMMd(context.lang);
    final sessions = ref.watch(sessionsProvider);

    void sheet(Widget Function(BuildContext) body) => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: body);

    return ListView(padding: pagePadding, children: [
      PageTitle(t.journey),
      Panel(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            SizedBox.square(
              dimension: 96,
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(value: plan.percent / 100, strokeWidth: 9, strokeCap: StrokeCap.round, backgroundColor: theme.colorScheme.surfaceContainerHighest, color: theme.colorScheme.secondary),
                Center(child: Text('${plan.percent.floor()}%', style: theme.textTheme.titleLarge)),
              ]),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t.day(plan.day < 0 ? 0 : plan.day)} ${t.ofDays(plan.totalDays)}', style: theme.textTheme.titleLarge),
                Text(t.juzDone(done.length), style: theme.textTheme.bodyMedium),
                Text(t.streak(streak.current), style: theme.textTheme.bodySmall),
              ]),
            ),
          ]),
          if (plan.estimate != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(t.estimated(date.format(plan.estimate!)), style: theme.textTheme.bodySmall)),
        ]),
      ),
      if (plan.behind && !plan.finished)
        Card(
          color: theme.colorScheme.secondaryContainer,
          child: ListTile(leading: const Icon(Icons.favorite_rounded), title: Text(t.catchUp), subtitle: plan.daysLeft > 0 ? Text(t.redistributed(plan.daysLeft)) : null),
        ),
      SectionTitle(t.todayTarget),
      if (plan.finished) Card(child: ListTile(leading: const Diamond(filled: true), title: Text(t.allDone))),
      if (!plan.finished)
        Group(children: [
          for (var i = 0; i < plan.sessions.length; i++)
            if (!plan.sessions[i].isEmpty)
              Builder(builder: (context) {
                final seg = plan.sessions[i];
                final complete = seg.isDone(store.reads);
                return ListTile(
                  leading: IconButton(
                    tooltip: complete ? t.undoSession : t.markSession,
                    iconSize: 30,
                    color: complete ? theme.colorScheme.primary : theme.colorScheme.outline,
                    icon: Icon(complete ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
                    onPressed: () => complete ? store.unmarkRead(seg.positions) : store.markRead(seg.positions, DateTime.now()),
                  ),
                  title: Text(t.session(prayerName(t, sessions[i])), style: theme.textTheme.titleMedium),
                  subtitle: Text(t.range(q.label(seg.positions.first % n), q.label(seg.positions.last % n)), style: theme.textTheme.bodySmall),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/read/${seg.positions.firstWhere((p) => !store.reads.containsKey(p), orElse: () => seg.positions.first) % n}?target=1'),
                );
              }),
        ]),
      SectionTitle(t.juzMap),
      Panel(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          JuzGrid(
            done: done,
            onTap: (j) async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(content: Text(done.contains(j) ? d.t.juzUnmarkConfirm(j) : d.t.juzMarkConfirm(j)), actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: Text(d.t.cancel)),
                  FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(d.t.yes)),
                ]),
              );
              if (ok != true) return;
              final positions = [for (var i = q.juzStart(j); i < q.juzEnd(j); i++) cycle * n + i];
              // Corrections are recorded as earlier reading so they do not count as today's effort.
              done.contains(j) ? store.unmarkRead(positions) : store.markRead(positions, addDays(today, -1));
            },
          ),
          Padding(padding: const EdgeInsets.all(8), child: Text(t.correctionHelp, textAlign: TextAlign.center, style: theme.textTheme.bodySmall)),
        ]),
      ),
      Group(children: [
        NavRow(icon: Icons.tune_rounded, title: t.setGoal, subtitle: '${t.times(khatam)} · ${t.ofDays(plan.totalDays)}', onTap: () => sheet((_) => const _GoalSheet())),
        NavRow(
          icon: Icons.calendar_month_rounded,
          title: t.calendar,
          onTap: () => sheet((_) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: _Calendar(start: s.startDate, days: plan.totalDays, today: today, active: store.reads.values.toSet()),
              )),
        ),
        NavRow(icon: Icons.bar_chart_rounded, title: t.statistics, onTap: () => context.push('/stats')),
      ]),
    ]);
  }
}

class _GoalSheet extends ConsumerWidget {
  const _GoalSheet();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final store = ref.watch(storeProvider);
    final today = ref.watch(todayProvider);
    final khatam = s.get<int>('khatam');
    final sessions = ref.watch(sessionsProvider);
    final all = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha', if (ref.watch(ramadanProvider)) 'tarawih'];
    return SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t.setGoal, style: Theme.of(context).textTheme.titleLarge),
        ListTile(
          title: Text(t.goal),
          trailing: DropdownButton<int>(
            value: khatam,
            items: [for (final v in {1, 2, 3, 4, 5, 6, khatam}.toList()..sort()) DropdownMenuItem(value: v, child: Text(t.times(v)))],
            onChanged: (v) => s.set('khatam', v),
          ),
        ),
        ListTile(
          title: Text(t.duration),
          trailing: DropdownButton<int>(
            value: s.get<int>('days'),
            items: [for (final v in {10, 15, 20, 29, 30, 60, 90, 180, 365, s.get<int>('days')}.toList()..sort()) DropdownMenuItem(value: v, child: Text('$v'))],
            onChanged: (v) => s.set('days', v),
          ),
        ),
        ListTile(
          title: Text(t.startDate),
          trailing: Text(DateFormat.yMMMd(context.lang).format(s.startDate)),
          onTap: () async {
            final d = await showDatePicker(context: context, initialDate: s.startDate, firstDate: addDays(today, -400), lastDate: addDays(today, 400));
            if (d != null) await s.set('start', dayKey(d));
          },
        ),
        ListTile(
          title: Text(t.sessions),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in all)
                FilterChip(
                  label: Text(prayerName(t, k)),
                  selected: sessions.contains(k),
                  onSelected: (v) {
                    final next = [for (final x in all) if (x == k ? v : sessions.contains(x)) x];
                    if (next.isNotEmpty) s.set('sessions', next);
                  },
                ),
            ]),
          ),
        ),
        TextButton.icon(
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(t.newCycle),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (d) => AlertDialog(content: Text(d.t.newCycleConfirm), actions: [
                TextButton(onPressed: () => Navigator.pop(d, false), child: Text(d.t.cancel)),
                FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(d.t.newCycle)),
              ]),
            );
            if (ok == true) {
              await store.clearReads();
              await s.set('start', dayKey(DateTime.now()));
            }
          },
        ),
        const SizedBox(height: 16),
      ]),
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.start, required this.days, required this.today, required this.active});
  final DateTime start, today;
  final int days;
  final Set<String> active;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final count = days > 120 ? 120 : days;
    final offset = days > 120 ? (daysBetween(start, today) - 60).clamp(0, days - 120) : 0;
    return Wrap(alignment: WrapAlignment.center, children: [
      for (var i = 0; i < count; i++)
        Builder(builder: (context) {
          final d = addDays(start, offset + i);
          final read = active.contains(dayKey(d));
          return Semantics(
            label: DateFormat.MMMd(context.lang).format(d),
            selected: read,
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.all(2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: read ? c.secondaryContainer : null,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: daysBetween(d, today) == 0 ? c.primary : c.outlineVariant, width: daysBetween(d, today) == 0 ? 2 : 1),
              ),
              child: Text('${d.day}', style: TextStyle(fontSize: 13, fontWeight: read ? FontWeight.w800 : FontWeight.w400)),
            ),
          );
        }),
    ]);
  }
}
