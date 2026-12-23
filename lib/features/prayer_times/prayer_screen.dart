import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';
import 'prayer_widgets.dart';
import 'location.dart';

const methods = {
  'KEMENAG': 'Kemenag RI (20°, 18°)',
  'SINGAPORE': 'MUIS Singapore',
  'MUSLIM_WORLD_LEAGUE': 'Muslim World League',
  'UMM_AL_QURA': 'Umm al-Qura',
  'EGYPTIAN': 'Egyptian',
  'KARACHI': 'Karachi',
  'NORTH_AMERICA': 'ISNA',
  'DUBAI': 'Dubai',
  'KUWAIT': 'Kuwait',
  'QATAR': 'Qatar',
  'MOON_SIGHTING_COMMITTEE': 'Moonsighting Committee',
};

class CalculationSettings extends StatelessWidget {
  const CalculationSettings(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<String>(
        value: s.get<String>('method'),
        isExpanded: true,
        decoration: InputDecoration(labelText: t.method),
        items: [for (final m in methods.entries) DropdownMenuItem(value: m.key, child: Text(m.value))],
        onChanged: (v) => s.set('method', v),
      ),
      DropdownButtonFormField<bool>(
        value: s.get<bool>('hanafi'),
        isExpanded: true,
        decoration: InputDecoration(labelText: t.asrMethod),
        items: [DropdownMenuItem(value: false, child: Text(t.asrShafi)), DropdownMenuItem(value: true, child: Text(t.asrHanafi))],
        onChanged: (v) => s.set('hanafi', v),
      ),
    ]);
  }
}

class Stepper_ extends StatelessWidget {
  const Stepper_({super.key, required this.label, required this.value, required this.onChanged, this.limit = 30});
  final String label;
  final int value, limit;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(label),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(tooltip: '−1', icon: const Icon(Icons.remove), onPressed: value > -limit ? () => onChanged(value - 1) : null),
          SizedBox(width: 32, child: Text('${value > 0 ? '+' : ''}$value', textAlign: TextAlign.center)),
          IconButton(tooltip: '+1', icon: const Icon(Icons.add), onPressed: value < limit ? () => onChanged(value + 1) : null),
        ]),
      );
}

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final adjust = s.map('adjust');
    return Scaffold(
      appBar: AppBar(title: Text(t.prayerTimes), actions: [IconButton(tooltip: t.adhanSettings, icon: const Icon(Icons.notifications_active_outlined), onPressed: () => context.push('/adhan'))]),
      body: ListView(padding: pagePadding, children: [
        if (s.hasLocation) ...[const PrayerHero(tappable: false), const SizedBox(height: 12), const PrayerList()],
        SectionTitle(t.location),
        Panel(child: LocationPicker(s)),
        Card(
          child: ExpansionTile(
            shape: const Border(),
            leading: const Icon(Icons.tune_rounded),
            title: Text(t.advanced),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              CalculationSettings(s),
              SectionTitle(t.adjustments),
              for (final k in adjust.keys) Stepper_(label: prayerName(t, k), value: adjust[k] as int, onChanged: (v) => s.set('adjust', {...adjust, k: v})),
              Stepper_(label: t.hijriAdjust, value: s.get<int>('hijriAdjust'), limit: 2, onChanged: (v) => s.set('hijriAdjust', v)),
            ],
          ),
        ),
      ]),
    );
  }
}
