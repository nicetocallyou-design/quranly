import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/widgets.dart';
import '../../domain/journey.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    final store = ref.watch(storeProvider);
    final s = ref.watch(settingsProvider);
    final plan = ref.watch(planProvider);
    final today = ref.watch(todayProvider);
    final khatam = s.get<int>('khatam');
    final perDay = <String, int>{};
    for (final d in store.reads.values) {
      perDay[d] = (perDay[d] ?? 0) + 1;
    }
    final streak = streaks(perDay.keys, today);
    final juz = [for (var c = 0; c < khatam; c++) completedJuz(q, store.reads, c).length].fold(0, (a, b) => a + b);
    int sum(DateTime from, DateTime to) {
      var total = 0;
      for (var d = from; !d.isAfter(to); d = addDays(d, 1)) {
        total += perDay[dayKey(d)] ?? 0;
      }
      return total;
    }

    final daily = [for (var i = 13; i >= 0; i--) (label: '${addDays(today, -i).day}', value: perDay[dayKey(addDays(today, -i))] ?? 0)];
    final weekly = [for (var i = 7; i >= 0; i--) (label: DateFormat.Md(context.lang).format(addDays(today, -i * 7 - 6)), value: sum(addDays(today, -i * 7 - 6), addDays(today, -i * 7)))];
    final monthly = [for (var i = 5; i >= 0; i--) (label: DateFormat.MMM(context.lang).format(DateTime(today.year, today.month - i)), value: sum(DateTime(today.year, today.month - i), DateTime(today.year, today.month - i + 1, 0)))];

    Widget stat(String label, String value) => SizedBox(
          width: (MediaQuery.sizeOf(context).width - 52) / 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
                Text(label),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(t.statistics)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Wrap(spacing: 12, children: [
          stat(t.totalJuz, '$juz'),
          stat(t.totalPages, '${completedPages(q, store.reads, khatam)}'),
          stat(t.totalVerses, '${store.reads.length}'),
          FutureBuilder<int>(future: store.sessionCount(), builder: (_, snap) => stat(t.totalSessions, '${snap.data ?? 0}')),
          stat(t.currentStreak, '${streak.current}'),
          stat(t.longestStreak, '${streak.longest}'),
        ]),
        Text(t.khatamPercent(plan.percent.toStringAsFixed(1))),
        if (plan.estimate != null) Text(t.estimated(DateFormat.yMMMd(context.lang).format(plan.estimate!))),
        for (final (title, data) in [(t.daily, daily), (t.weekly, weekly), (t.monthly, monthly)]) ...[
          SectionTitle('$title · ${t.versesUnit}'),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: _Bars(data))),
        ],
      ]),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars(this.data);
  final List<({String label, int value})> data;
  @override
  Widget build(BuildContext context) {
    final max = data.fold(1, (m, e) => e.value > m ? e.value : m);
    return SizedBox(
      height: 150,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final e in data)
          Expanded(
            child: Semantics(
              label: '${e.label}: ${e.value}',
              excludeSemantics: true,
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (e.value > 0) FittedBox(child: Text('${e.value}', style: const TextStyle(fontSize: 11))),
                Container(
                  height: e.value == 0 ? 2 : 100 * e.value / max,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.secondary, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                ),
                const SizedBox(height: 4),
                FittedBox(child: Text(e.label, style: const TextStyle(fontSize: 10))),
              ]),
            ),
          ),
      ]),
    );
  }
}
