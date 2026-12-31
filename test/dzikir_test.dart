import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/amal/dzikir_screen.dart';

void main() {
  test('morning and evening dzikir are complete in both languages', () {
    for (final name in ['morning_id', 'morning_en', 'evening_id', 'evening_en']) {
      final list = parseDzikir(File('assets/dzikir/$name.json').readAsStringSync());
      expect(list.length, 19, reason: name);
      for (final d in list) {
        expect([d.title, d.arabic, d.latin, d.translation, d.source].every((s) => s.trim().isNotEmpty), isTrue, reason: '$name ${d.title}');
        expect(timesOf(d), inInclusiveRange(1, 100));
      }
    }
  });
}
