import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';
import 'hero_photo.dart';

/// The next prayer with its countdown, and today's five times underneath.
class PrayerHero extends ConsumerWidget {
  const PrayerHero({super.key, this.tappable = true});
  final bool tappable;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final times = ref.watch(prayerTimesProvider).value ?? const [];
    final next = nextPrayer(times, now);
    const faded = Color(0xFFDCE4DF); // light enough to read over the photo
    final located = s.hasLocation;
    final image = ref.watch(heroImage((lat: located ? s.num_('lat') : null, lng: located ? s.num_('lng') : null, place: s.get<String?>('place'), day: now.difference(DateTime(2026)).inDays))).valueOrNull;
    return Material(
      color: Brand.deep,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (image != null)
          Positioned.fill(
            child: Image.file(
              image.file,
              key: const Key('heroPhoto'),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        // Clear enough at the top to see the mosque, nearly solid behind the prayer times.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.4, 0.75],
                colors: [Brand.deep.withValues(alpha: 0.25), Brand.deep.withValues(alpha: 0.7), Brand.deep.withValues(alpha: 0.95)],
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: InkWell(
        onTap: tappable ? () => context.push('/prayer') : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Brand.ivory, shadows: [Shadow(color: Color(0x99000000), blurRadius: 6)]),
            child: next == null
                ? Row(children: [
                    const Icon(Icons.location_on_rounded, color: Brand.gold),
                    const SizedBox(width: 12),
                    Expanded(child: Text(s.hasLocation ? '…' : t.noLocation)),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      const Icon(Icons.location_on_rounded, size: 16, color: Brand.gold),
                      const SizedBox(width: 4),
                      Expanded(child: Text(s.get<String?>('place') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: faded))),
                    ]),
                    const SizedBox(height: 4),
                    Text(image == null ? '' : image.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, color: faded)),
                    Text(image == null ? '' : 'Foto: ${image.credit}', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: const TextStyle(fontSize: 9, color: faded)),
                    const SizedBox(height: 56),
                    Text(t.nextPrayer, style: const TextStyle(fontSize: 13, color: faded)),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Expanded(child: Text(prayerName(t, next.key), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.15))),
                      Text(clock(next.time), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w500, color: Brand.gold, height: 1.15)),
                    ]),
                    Text(t.inTime(countdown(next.time.difference(now))), style: const TextStyle(fontSize: 14, color: faded, fontFeatures: [FontFeature.tabularFigures()])),
                    const SizedBox(height: 16),
                    Row(children: [
                      for (final k in prayerKeys)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(color: k == next.key ? Brand.emerald : null, borderRadius: BorderRadius.circular(12)),
                            child: Column(children: [
                              FittedBox(child: Text(prayerName(t, k), style: TextStyle(fontSize: 11.5, color: k == next.key ? Brand.gold : faded))),
                              const SizedBox(height: 2),
                              FittedBox(child: Text(clock(times.first[k]!), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
                            ]),
                          ),
                        ),
                    ]),
                  ]),
          ),
        ),
          ),
        ),
      ]),
    );
  }
}

/// Imsak, sunrise and the five prayers for today.
class PrayerList extends ConsumerWidget {
  const PrayerList({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final times = ref.watch(prayerTimesProvider).value;
    if (times == null || times.isEmpty) return const SizedBox.shrink();
    final next = nextPrayer(times, ref.watch(clockProvider).value ?? DateTime.now());
    return Card(
      child: Column(children: [
        for (final k in ['imsak', 'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'])
          ListTile(
            dense: true,
            selected: next != null && times.first[k] == next.time,
            selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
            title: Text(prayerName(t, k), style: Theme.of(context).textTheme.bodyLarge),
            trailing: Text(clock(times.first[k]!), style: Theme.of(context).textTheme.titleMedium),
          ),
      ]),
    );
  }
}

/// Five round toggles: tap a prayer once it has been prayed.
class PrayerChecklist extends ConsumerWidget {
  const PrayerChecklist({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final today = ref.watch(todayProvider);
    final c = Theme.of(context).colorScheme;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: FutureBuilder(
        future: store.checks(today),
        builder: (context, snap) => Row(children: [
          for (final k in prayerKeys)
            Expanded(
              child: Semantics(
                button: true,
                toggled: snap.data?.contains(k) ?? false,
                label: prayerName(context.t, k),
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => store.setCheck(today, k, !(snap.data?.contains(k) ?? false)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (snap.data?.contains(k) ?? false) ? c.primary : null,
                          border: Border.all(color: (snap.data?.contains(k) ?? false) ? c.primary : c.outline, width: 1.5),
                        ),
                        child: (snap.data?.contains(k) ?? false) ? Icon(Icons.check_rounded, color: c.onPrimary) : null,
                      ),
                      const SizedBox(height: 6),
                      FittedBox(child: Text(prayerName(context.t, k), style: Theme.of(context).textTheme.bodySmall)),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
