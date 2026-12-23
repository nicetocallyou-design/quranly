import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../design_system/widgets.dart';
import '../../domain/journey.dart';
import '../adhan/adhan_screen.dart';
import '../prayer_times/location.dart';
import '../prayer_times/prayer_screen.dart';
import '../profile/profile_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  static const _count = 4;

  Future<void> _finish() async {
    final s = ref.read(settingsProvider);
    await s.setAll({'onboarded': true, 'start': s.get<String?>('start') ?? dayKey(DateTime.now())});
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final (String title, Widget body) = switch (_step) {
      0 => (
          t.ob1Title,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(child: QuranlySymbol(size: 120)),
            const SizedBox(height: 20),
            Text(t.ob1Body, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Text(t.obLang, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            LanguageChoice(s),
            const SizedBox(height: 16),
            Text(t.obTheme, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ThemeChoice(s),
          ])
        ),
      1 => (
          t.setLocation,
          Column(children: [
            LocationPicker(s),
            const SizedBox(height: 8),
            ExpansionTile(shape: const Border(), title: Text(t.method), children: [CalculationSettings(s)]),
          ])
        ),
      2 => (
          t.adhan,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Card(
              child: SwitchListTile(
                title: Text(t.adhanGlobal),
                subtitle: Text(t.soundFull),
                value: s.get<bool>('adhanOn'),
                onChanged: (v) async {
                  await s.set('adhanOn', v);
                  if (v) await Native.requestPermission('notifications');
                },
              ),
            ),
            if (s.get<bool>('adhanOn')) const PermissionCard(),
          ])
        ),
      _ => (
          t.goal,
          Column(children: [
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [for (final n in [1, 2, 3]) ChoiceChip(label: Text(t.times(n)), selected: s.get<int>('khatam') == n, onSelected: (_) => s.set('khatam', n))]),
            const SizedBox(height: 24),
            const JuzGrid(done: {}),
            const SizedBox(height: 16),
            Text(t.obReadyBody, textAlign: TextAlign.center),
          ])
        ),
    };
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              for (var i = 0; i < _count; i++) Diamond(size: 7, filled: i <= _step),
              const Spacer(),
              TextButton(key: const Key('skip'), onPressed: _finish, child: Text(t.skip)),
            ]),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 20),
            Expanded(child: SingleChildScrollView(key: ValueKey(_step), child: body)),
            const SizedBox(height: 12),
            FilledButton(key: const Key('continue'), onPressed: _step == _count - 1 ? _finish : () => setState(() => _step++), child: Text(_step == _count - 1 ? t.begin : t.continueBtn)),
          ]),
        ),
      ),
    );
  }
}
