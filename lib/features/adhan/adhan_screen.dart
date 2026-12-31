import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';

class AdhanScreen extends ConsumerStatefulWidget {
  const AdhanScreen({super.key});
  @override
  ConsumerState<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends ConsumerState<AdhanScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Permissions can be granted or revoked in system settings while we are away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(settingsProvider).syncNative();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.t.adhanSettings)),
      body: ListView(padding: pagePadding, children: [const PermissionCard(), AdhanSettings(s)]),
    );
  }
}

/// Shows only what is still missing; a single confirmation once everything is allowed.
class PermissionCard extends StatefulWidget {
  const PermissionCard({super.key});
  @override
  State<PermissionCard> createState() => _PermissionCardState();
}

class _PermissionCardState extends State<PermissionCard> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    return FutureBuilder<Map<Object?, Object?>>(
      future: Native.permissions(),
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) return const SizedBox.shrink();
        final missing = [('notifications', t.permNotif), ('exact', t.permExact), ('battery', t.permBattery), ('volume', t.permVolume)].where((e) => p[e.$1] != true).toList();
        if (missing.isEmpty) {
          return Card(child: ListTile(leading: Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary), title: Text(t.permReady)));
        }
        return Card(
          color: theme.colorScheme.secondaryContainer,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text(t.permNeeded, style: theme.textTheme.titleMedium)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(t.permWhy, style: theme.textTheme.bodySmall)),
            for (final e in missing)
              ListTile(
                leading: const Icon(Icons.radio_button_unchecked_rounded),
                title: Text(e.$2),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Native.requestPermission(e.$1);
                  await Future<void>.delayed(const Duration(seconds: 1));
                  if (mounted) setState(() {});
                },
              ),
          ]),
        );
      },
    );
  }
}

class _VolumeSlider extends StatefulWidget {
  const _VolumeSlider(this.s);
  final AppSettings s;
  @override
  State<_VolumeSlider> createState() => _VolumeSliderState();
}

class _VolumeSliderState extends State<_VolumeSlider> {
  double? _drag;
  @override
  Widget build(BuildContext context) {
    final v = _drag ?? widget.s.num_('volume');
    // Saved on release: every save reschedules the alarms.
    return Slider(
      value: v,
      divisions: 10,
      label: '${(v * 100).round()}%',
      onChanged: (x) => setState(() => _drag = x),
      onChangeEnd: (x) async {
        await widget.s.set('volume', x);
        if (mounted) setState(() => _drag = null);
      },
    );
  }
}

Map<String, String> _soundNames(AppLocalizations t) => {'full': t.soundFull, 'short': t.soundShort, 'notify': t.soundNotify, 'silent': t.soundSilent, 'custom': t.soundCustom};

class AdhanSettings extends ConsumerWidget {
  const AdhanSettings(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final on = s.map('adhanPrayers'), sounds = s.map('sounds');
    final names = _soundNames(t);
    final enabled = s.get<bool>('adhanOn');
    final times = ref.watch(prayerTimesProvider).value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: SwitchListTile(
          key: const Key('adhanGlobal'),
          secondary: const IconBadge(Icons.notifications_active_rounded),
          title: Text(t.adhanGlobal, style: theme.textTheme.titleMedium),
          value: enabled,
          onChanged: (v) async {
            await s.set('adhanOn', v);
            if (v) await Native.requestPermission('notifications');
          },
        ),
      ),
      Group(children: [
        for (final k in prayerKeys)
          ListTile(
            title: Text(prayerName(t, k), style: theme.textTheme.titleMedium),
            subtitle: Text([if (times != null && times.isNotEmpty) clock(times.first[k]!), names[sounds[k]]!].join(' · '), style: theme.textTheme.bodySmall),
            trailing: Switch(value: on[k] as bool, onChanged: enabled ? (v) => s.set('adhanPrayers', {...on, k: v}) : null),
            onTap: () => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => _SoundSheet(k)),
          ),
      ]),
      Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text(t.fajrNote, style: theme.textTheme.bodySmall)),
      SectionTitle(t.testSection),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(onPressed: () => Native.testAdhan('dhuhr'), icon: const Icon(Icons.play_arrow_rounded), label: Text(t.testAdhan)),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: Native.stopAdhan, icon: const Icon(Icons.stop_rounded), label: Text(t.stop)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              await Native.requestPermission('notifications');
              await Native.testAlarm(60);
              if (context.mounted) context.toast(context.t.testScheduled);
            },
            child: Text(t.testAlarm, textAlign: TextAlign.center),
          ),
        ]),
      ),
      Card(
        child: ExpansionTile(
          shape: const Border(),
          leading: const Icon(Icons.tune_rounded),
          title: Text(t.advanced),
          children: [
            ListTile(title: Text(t.volume), subtitle: _VolumeSlider(s)),
            ListTile(
              title: Text(t.preReminder),
              trailing: DropdownButton<int>(
                value: s.get<int>('preMinutes'),
                items: [for (final m in [0, 5, 10, 15, 30]) DropdownMenuItem(value: m, child: Text(m == 0 ? t.off : t.minutes(m)))],
                onChanged: (v) => s.set('preMinutes', v),
              ),
            ),
            SwitchListTile(title: Text(t.prayerNotif), value: s.get<bool>('prayerNotif'), onChanged: (v) => s.set('prayerNotif', v)),
            Padding(padding: const EdgeInsets.all(16), child: Text(t.forceStopNote, style: theme.textTheme.bodySmall)),
            FutureBuilder<int>(future: Native.scheduledCount(), builder: (_, snap) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t.scheduledCount(snap.data ?? 0), style: theme.textTheme.bodySmall))),
          ],
        ),
      ),
    ]);
  }
}

class _SoundSheet extends ConsumerWidget {
  const _SoundSheet(this.prayer);
  final String prayer;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final sounds = s.map('sounds');
    Future<void> pick() async {
      final path = await Native.pickSound();
      if (path != null) await s.setAll({'customSound': path, 'sounds': {...sounds, prayer: 'custom'}});
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t.soundFor(prayerName(t, prayer)), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final e in _soundNames(t).entries)
            RadioListTile<String>(
              title: Text(e.value),
              value: e.key,
              groupValue: sounds[prayer] as String,
              onChanged: (v) async {
                if (v == 'custom' && s.get<String?>('customSound') == null) {
                  await pick();
                } else {
                  await s.set('sounds', {...sounds, prayer: v});
                }
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(children: [
              Expanded(child: FilledButton.icon(onPressed: () => Native.testAdhan(prayer), icon: const Icon(Icons.play_arrow_rounded), label: Text(t.preview))),
              const SizedBox(width: 8),
              IconButton.outlined(tooltip: t.stop, onPressed: Native.stopAdhan, icon: const Icon(Icons.stop_rounded)),
              const SizedBox(width: 8),
              IconButton.outlined(tooltip: t.pickSound, onPressed: pick, icon: const Icon(Icons.library_music_rounded)),
            ]),
          ),
        ]),
      ),
    );
  }
}
