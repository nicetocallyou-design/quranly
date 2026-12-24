import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/common.dart';
import '../core/settings.dart';
import '../design_system/theme.dart';
import 'router.dart';
import 'splash.dart';

class QuranlyApp extends ConsumerStatefulWidget {
  const QuranlyApp({super.key});
  @override
  ConsumerState<QuranlyApp> createState() => _QuranlyAppState();
}

class _QuranlyAppState extends ConsumerState<QuranlyApp> {
  bool _splash = true; // once per process: returning from background never replays it
  late final _router = buildRouter(ref);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'QURANLY',
      debugShowCheckedModeBanner: false,
      theme: quranlyTheme(Brightness.light),
      darkTheme: quranlyTheme(Brightness.dark),
      themeMode: s.themeMode,
      locale: s.locale,
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      localeResolutionCallback: (device, supported) => device?.languageCode == 'en' ? const Locale('en') : const Locale('id'),
      routerConfig: _router,
      builder: (context, child) {
        // Status and navigation bars follow the theme again once the green splash is gone.
        final theme = Theme.of(context);
        final base = theme.brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: base.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: theme.colorScheme.surface, systemNavigationBarIconBrightness: base.statusBarIconBrightness),
          child: Stack(children: [
            child!,
            if (_splash) Positioned.fill(child: Splash(onDone: () => setState(() => _splash = false))),
          ]),
        );
      },
    );
  }
}
