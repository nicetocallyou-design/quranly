import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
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
      body: ListView(padding: const EdgeInsets.all(20), children: [AdhanSettings(s), const SizedBox(height: 12), const PermissionCard()]),
    );
  }
}

class PermissionCard extends StatefulWidget {
  const PermissionCard({super.key});
  @override
  State<PermissionCard> createState() => _PermissionCardState();
}

class _PermissionCardState extends State<PermissionCard> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return FutureBuilder<Map<Object?, Object?>>(
      future: Native.permissions(),
      builder: (context, snap) {
        final p = snap.data ?? const {};
        Widget row(String key, String label) => ListTile(
              title: Text(label),
              subtitle: p[key] == true ? Text(t.granted) : null,
              trailing: Icon(p[key] == true ? Icons.check_circle : Icons.chevron_right),
              onTap: p[key] == true
                  ? null
                  : () async {
                      await Native.requestPermission(key);
                      await Future<void>.delayed(const Duration(seconds: 1));
                      if (mounted) setState(() {});
                    },
            );
        return Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.all(16), child: Text(t.permWhy)),
            row('notifications', t.permNotif),
            row('exact', t.permExact),
            row('battery', t.permBattery),
            Padding(padding: const EdgeInsets.all(16), child: Text(t.forceStopNote, style: const TextStyle(fontSize: 12))),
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

class AdhanSettings extends StatelessWidget {
  const AdhanSettings(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final on = s.map('adhanPrayers'), sounds = s.map('sounds');
    final names = {'full': t.soundFull, 'short': t.soundShort, 'notify': t.soundNotify, 'silent': t.soundSilent, 'custom': t.soundCustom};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: SwitchListTile(
          key: const Key('adhanGlobal'),
          title: Text(t.adhanGlobal, style: const TextStyle(fontWeight: FontWeight.w700)),
          value: s.get<bool>('adhanOn'),
          onChanged: (v) async {
            await s.set('adhanOn', v);
            if (v) await Native.requestPermission('notifications');
          },
        ),
      ),
      for (final k in prayerKeys)
        Card(
          child: Column(children: [
            SwitchListTile(title: Text(prayerName(t, k)), value: on[k] as bool, onChanged: s.get<bool>('adhanOn') ? (v) => s.set('adhanPrayers', {...on, k: v}) : null),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: sounds[k] as String,
                    hint: Text(t.soundFor(prayerName(t, k))),
                    items: [for (final e in names.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) async {
                      if (v == 'custom' && s.get<String?>('customSound') == null) {
                        final path = await Native.pickSound();
                        if (path == null) return;
                        await s.set('customSound', path);
                      }
                      await s.set('sounds', {...sounds, k: v});
                    },
                  ),
                ),
                IconButton(tooltip: t.testAdhan, icon: const Icon(Icons.play_circle_outline), onPressed: () => Native.testAdhan(k)),
              ]),
            ),
          ]),
        ),
      Text(t.fajrNote, style: const TextStyle(fontSize: 12)),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () async {
          final path = await Native.pickSound();
          if (path != null) await s.set('customSound', path);
        },
        icon: const Icon(Icons.library_music_outlined),
        label: Text(t.pickSound),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: Native.stopAdhan, child: Text(t.stop))),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: OutlinedButton(
          onPressed: () async {
            await Native.requestPermission('notifications');
            await Native.testAlarm(60);
            if (context.mounted) context.toast(context.t.testScheduled);
          },
          child: Text(t.testAlarm, textAlign: TextAlign.center),
        )),
      ]),
      SectionTitle(t.volume),
      _VolumeSlider(s),
      ListTile(
        title: Text(t.preReminder),
        trailing: DropdownButton<int>(
          value: s.get<int>('preMinutes'),
          items: [for (final m in [0, 5, 10, 15, 30]) DropdownMenuItem(value: m, child: Text(m == 0 ? t.off : t.minutes(m)))],
          onChanged: (v) => s.set('preMinutes', v),
        ),
      ),
      SwitchListTile(title: Text(t.prayerNotif), value: s.get<bool>('prayerNotif'), onChanged: (v) => s.set('prayerNotif', v)),
      FutureBuilder<int>(future: Native.scheduledCount(), builder: (_, snap) => Text(t.scheduledCount(snap.data ?? 0))),
    ]);
  }
}
