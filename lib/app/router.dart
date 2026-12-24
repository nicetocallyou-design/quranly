import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/common.dart';
import '../core/native.dart';
import '../core/settings.dart';
import '../features/adhan/adhan_screen.dart';
import '../features/amal/amal_screen.dart';
import '../features/audio/downloads_screen.dart';
import '../features/audio/player_bar.dart';
import '../features/home/home_screen.dart';
import '../features/journey/journey_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/prayer_times/prayer_screen.dart';
import '../features/qibla/qibla.dart';
import '../features/profile/profile_screen.dart';
import '../features/quran/quran_screen.dart';
import '../features/quran_reader/reader_screen.dart';
import '../features/ramadan/ramadan_screen.dart';
import '../features/statistics/statistics_screen.dart';

GoRouter buildRouter(WidgetRef ref) {
  final router = GoRouter(
    initialLocation: ref.read(settingsProvider).get<bool>('onboarded') ? '/' : '/onboarding',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _Shell(shell),
        branches: [
          for (final r in <(String, Widget)>[('/', const HomeScreen()), ('/quran', const QuranScreen()), ('/journey', const JourneyScreen()), ('/amal', const AmalScreen()), ('/profile', const ProfileScreen())])
            StatefulShellBranch(routes: [GoRoute(path: r.$1, builder: (_, _) => r.$2)]),
        ],
      ),
      GoRoute(path: '/amal/:page', builder: (_, s) => AmalPage(s.pathParameters['page']!)),
      GoRoute(path: '/settings/:page', builder: (_, s) => SettingsPage(s.pathParameters['page']!)),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/read/:ayah', builder: (_, s) {
        final i = int.tryParse(s.pathParameters['ayah']!) ?? 0;
        return ReaderScreen(key: ValueKey(i), start: i.clamp(0, 6235), target: s.uri.queryParameters['target'] == '1');
      }),
      GoRoute(path: '/qibla', builder: (_, _) => const QiblaScreen()),
      GoRoute(path: '/prayer', builder: (_, _) => const PrayerScreen()),
      GoRoute(path: '/adhan', builder: (_, _) => const AdhanScreen()),
      GoRoute(path: '/ramadan', builder: (_, _) => const RamadanScreen()),
      GoRoute(path: '/downloads', builder: (_, _) => const DownloadsScreen()),
      GoRoute(path: '/stats', builder: (_, _) => const StatisticsScreen()),
    ],
  );
  // Widgets and notifications open the app on a specific page.
  void open(String route) {
    if (!ref.read(settingsProvider).get<bool>('onboarded')) return;
    if (route == 'continue') {
      router.push('/read/${ref.read(settingsProvider).get<int>('lastAyah')}');
    } else if (route == 'journey') {
      router.go('/journey');
    } else if (route == 'prayer') {
      router.push('/prayer');
    }
  }

  Native.onRoute = open;
  Native.initialRoute().then((r) {
    if (r != null) open(r);
  });
  return router;
}

class _Shell extends ConsumerWidget {
  const _Shell(this.shell);
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    pushWidgetData(t, ref.watch(quranProvider), ref.watch(planProvider), ref.watch(settingsProvider).get<int>('lastAyah'));
    return Scaffold(
      body: SafeArea(bottom: false, child: shell),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const PlayerBar(),
        NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: t.home),
            NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book_rounded), label: t.quran),
            NavigationDestination(icon: const Icon(Icons.flag_outlined), selectedIcon: const Icon(Icons.flag_rounded), label: t.journey),
            NavigationDestination(icon: const Icon(Icons.volunteer_activism_outlined), selectedIcon: const Icon(Icons.volunteer_activism_rounded), label: t.amal),
            NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view_rounded), label: t.profile),
          ],
        ),
      ]),
    );
  }
}
