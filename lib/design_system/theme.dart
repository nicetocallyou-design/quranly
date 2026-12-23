import 'package:flutter/material.dart';

abstract final class Brand {
  static const emerald = Color(0xFF174B3B), deep = Color(0xFF102F27), ivory = Color(0xFFF5F1E7);
  static const gold = Color(0xFFC7AE78), goldInk = Color(0xFF735D2E), charcoal = Color(0xFF202522);
  static const gray = Color(0xFF898F89), nightBg = Color(0xFF0D1F1A), nightSurface = Color(0xFF172B25);
}

ThemeData quranlyTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: dark ? const Color(0xFF7FC2A8) : Brand.emerald,
    onPrimary: dark ? Brand.deep : Colors.white,
    primaryContainer: dark ? Brand.emerald : Brand.deep,
    onPrimaryContainer: Brand.ivory,
    secondary: dark ? Brand.gold : Brand.goldInk,
    onSecondary: dark ? Brand.deep : Colors.white,
    secondaryContainer: dark ? const Color(0xFF26453B) : const Color(0xFFE5DCC4),
    onSecondaryContainer: dark ? Brand.ivory : Brand.deep,
    error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFA8281E),
    onError: dark ? Brand.deep : Colors.white,
    surface: dark ? Brand.nightBg : Brand.ivory,
    onSurface: dark ? const Color(0xFFEDEBE3) : Brand.charcoal,
    onSurfaceVariant: dark ? const Color(0xFFB3BDB6) : const Color(0xFF56605A),
    surfaceContainerLow: dark ? Brand.nightSurface : const Color(0xFFFDFBF5),
    surfaceContainer: dark ? Brand.nightSurface : const Color(0xFFFDFBF5),
    surfaceContainerHigh: dark ? const Color(0xFF1F362F) : const Color(0xFFFFFDF8),
    surfaceContainerHighest: dark ? const Color(0xFF274038) : const Color(0xFFEAE4D5),
    outline: Brand.gray,
    outlineVariant: dark ? const Color(0xFF2C4239) : const Color(0xFFDFD8C6),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Jakarta', scaffoldBackgroundColor: scheme.surface);
  return base.copyWith(
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent, centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: scheme.onSurface)),
    cardTheme: CardThemeData(color: scheme.surfaceContainerLow, elevation: dark ? 0 : 1, shadowColor: const Color(0x22102F27),
        margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: scheme.surfaceContainerLow, indicatorColor: scheme.secondaryContainer, height: 68),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(48, 48))),
  );
}
