import 'package:flutter/material.dart';

abstract final class Brand {
  static const emerald = Color(0xFF174B3B), deep = Color(0xFF102F27), ivory = Color(0xFFF5F1E7);
  static const gold = Color(0xFFC7AE78), goldInk = Color(0xFF735D2E), charcoal = Color(0xFF202522);
  static const gray = Color(0xFF898F89), nightBg = Color(0xFF0D1F1A), nightSurface = Color(0xFF172B25);
}

/// Spacing is a 4 px scale; these are the two values every screen shares.
const pagePadding = EdgeInsets.fromLTRB(20, 16, 20, 32);
const cardRadius = 20.0;

ThemeData quranlyTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: dark ? const Color(0xFF8FD0B6) : Brand.emerald,
    onPrimary: dark ? Brand.deep : Colors.white,
    primaryContainer: dark ? Brand.emerald : Brand.deep,
    onPrimaryContainer: Brand.ivory,
    secondary: dark ? Brand.gold : Brand.goldInk,
    onSecondary: dark ? Brand.deep : Colors.white,
    secondaryContainer: dark ? const Color(0xFF284A3E) : const Color(0xFFEBE2CA),
    onSecondaryContainer: dark ? Brand.ivory : Brand.deep,
    error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFA8281E),
    onError: dark ? Brand.deep : Colors.white,
    surface: dark ? Brand.nightBg : Brand.ivory,
    onSurface: dark ? const Color(0xFFEDEBE3) : Brand.charcoal,
    onSurfaceVariant: dark ? const Color(0xFFAFBBB3) : const Color(0xFF56605A),
    surfaceContainerLow: dark ? Brand.nightSurface : const Color(0xFFFFFDF8),
    surfaceContainer: dark ? Brand.nightSurface : const Color(0xFFFFFDF8),
    surfaceContainerHigh: dark ? const Color(0xFF1F362F) : const Color(0xFFFFFDF8),
    surfaceContainerHighest: dark ? const Color(0xFF274038) : const Color(0xFFEDE7D8),
    outline: Brand.gray,
    outlineVariant: dark ? const Color(0xFF294138) : const Color(0xFFE4DDCB),
  );
  TextStyle text(double size, FontWeight w, [double height = 1.35]) => TextStyle(fontFamily: 'Jakarta', fontSize: size, fontWeight: w, height: height, color: scheme.onSurface);
  final button = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Jakarta', scaffoldBackgroundColor: scheme.surface);
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: text(28, FontWeight.w700, 1.2),
      headlineSmall: text(24, FontWeight.w700, 1.2),
      titleLarge: text(20, FontWeight.w700, 1.25),
      titleMedium: text(16, FontWeight.w700),
      bodyLarge: text(16, FontWeight.w500),
      bodyMedium: text(14, FontWeight.w400, 1.5),
      bodySmall: text(12.5, FontWeight.w500).copyWith(color: scheme.onSurfaceVariant),
    ),
    appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text(20, FontWeight.w700)),
    cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius), side: BorderSide(color: scheme.outlineVariant))),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.secondaryContainer,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => text(12, s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: dark ? Brand.gold : null, foregroundColor: dark ? Brand.deep : null, minimumSize: const Size(48, 52), shape: button, textStyle: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700, fontSize: 15))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48), shape: button, side: BorderSide(color: scheme.outlineVariant))),
    chipTheme: base.chipTheme.copyWith(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), side: BorderSide(color: scheme.outlineVariant), selectedColor: scheme.secondaryContainer),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.outlineVariant)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.outlineVariant))),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surfaceContainerLow, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16), minVerticalPadding: 12),
    tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(12)),
        labelColor: scheme.onSecondaryContainer,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w500),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4)),
  );
}
