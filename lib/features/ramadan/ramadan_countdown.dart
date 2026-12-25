import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../domain/journey.dart';
import 'ramadan_screen.dart';

/// What the Home card counts down to: days until Ramadan, or during it the next imsak or iftar.
/// [days] are the dates of the current or next Ramadan. Null means there is nothing to show.
({int? daysLeft, String? event, DateTime? at})? ramadanCountdown(List<DateTime> days, List<Map<String, DateTime>> times, DateTime now) {
  if (days.isEmpty) return null;
  final left = daysBetween(now, days.first);
  if (left > 0) return left > 100 ? null : (daysLeft: left, event: null, at: null);
  ({int? daysLeft, String? event, DateTime? at})? next;
  for (final day in times) {
    for (final k in const ['imsak', 'maghrib']) {
      final t = day[k];
      // Only fasting days count: no imsak countdown on the morning of Eid.
      if (t == null || !t.isAfter(now) || !days.any((d) => daysBetween(d, t) == 0)) continue;
      if (next == null || t.isBefore(next.at!)) next = (daysLeft: null, event: k, at: t);
    }
  }
  return next;
}

class RamadanCountdownCard extends ConsumerWidget {
  const RamadanCountdownCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final c = ramadanCountdown(ref.watch(ramadanDaysProvider).value ?? const [], ref.watch(prayerTimesProvider).value ?? const [], now);
    if (c == null) return const SizedBox.shrink();
    final title = c.daysLeft != null
        ? t.daysToRamadan(c.daysLeft!)
        : c.event == 'imsak'
            ? t.imsakIn(countdown(c.at!.difference(now)))
            : t.iftarIn(countdown(c.at!.difference(now)));
    return Card(
      child: ListTile(
        leading: Icon(Icons.nightlight_round, color: theme.colorScheme.secondary),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(c.daysLeft != null ? t.ramadanEstimate : clock(c.at!), style: theme.textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push('/ramadan'),
      ),
    );
  }
}
