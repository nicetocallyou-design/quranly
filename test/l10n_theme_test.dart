import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/design_system/theme.dart';
import 'package:quranly/design_system/widgets.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + .05) / (min(x, y) + .05);
}

void main() {
  Set<String> keys(String f) => (jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>).keys.where((k) => !k.startsWith('@')).toSet();

  test('Indonesian and English have the same keys', () {
    expect(keys('lib/localization/app_id.arb'), keys('lib/localization/app_en.arb'));
  });

  test('text colours meet WCAG AA in both themes', () {
    for (final b in Brightness.values) {
      final c = quranlyTheme(b).colorScheme;
      for (final pair in [(c.onSurface, c.surface), (c.onSurfaceVariant, c.surface), (c.primary, c.surface), (c.secondary, c.surface), (c.onPrimary, c.primary), (c.onSecondaryContainer, c.secondaryContainer)]) {
        expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5), reason: '$b $pair');
      }
    }
  });

  testWidgets('juz grid renders thirty diamonds on a narrow screen', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: quranlyTheme(Brightness.dark), home: const Scaffold(body: SizedBox(width: 320, child: JuzGrid(done: {1, 2})))));
    expect(find.byType(Diamond), findsNWidgets(30));
    expect(tester.takeException(), isNull);
  });
}
