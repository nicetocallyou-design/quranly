import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/data/quran_repository.dart';
import 'package:quranly/features/amal/duas.dart';

void main() {
  final q = Quran.parse(File('assets/quran/quran.json').readAsStringSync());

  test('114 surahs, 6236 verses, numbering is contiguous', () {
    expect(q.surahs.length, 114);
    expect(q.ayahs.length, 6236);
    for (final s in q.surahs) {
      for (var n = 1; n <= s.count; n++) {
        final a = q.at(s.number, n);
        expect((a.surah, a.number), (s.number, n));
      }
    }
  });

  test('30 juz start at the Madinah mushaf boundaries', () {
    const starts = ['1:1', '2:142', '2:253', '3:93', '4:24', '4:148', '5:82', '6:111', '7:88', '8:41', '9:93', '11:6', '12:53', '15:1', '17:1', '18:75', '21:1', '23:1', '25:21', '27:56', '29:46', '33:31', '36:28', '39:32', '41:47', '46:1', '51:31', '58:1', '67:1', '78:1'];
    expect([for (var j = 1; j <= 30; j++) q.ayahs[q.juzStart(j)].ref], starts);
    for (var j = 1; j <= 30; j++) {
      final sum = [for (var i = q.juzStart(j); i < q.juzEnd(j); i++) q.weight(i)].reduce((a, b) => a + b);
      expect(sum, closeTo(1, 1e-9));
    }
  });

  test('604 pages cover every verse once, in order', () {
    final all = [for (var p = 1; p <= 604; p++) ...q.page(p)];
    expect(all.length, 6236);
    expect(all.first.ref, '1:1');
    expect(q.page(1).length, 7);
    expect(q.page(604).last.ref, '114:6');
    expect(q.at(2, 255).page, 42);
  });

  test('every verse has Arabic with diacritics and both translations', () {
    for (final a in q.ayahs) {
      expect(a.arabic.trim(), isNotEmpty);
      // 20:1 (Ta-Ha) is written without any mark.
      if (a.ref != '20:1') expect(RegExp(r'[\u064B-\u0653]').hasMatch(a.arabic), isTrue, reason: a.ref);
      expect(a.id, isNotEmpty);
      expect(a.en, isNotEmpty);
      expect(RegExp(r'[^(\d]\s?\d+\)').hasMatch(a.id), isFalse, reason: a.ref);
    }
  });

  test('search by reference, surah name and keyword', () {
    expect(q.search('2:255', 'id').single.ref, '2:255');
    expect(q.search('2:999', 'id'), isEmpty);
    expect(q.searchSurahs('yasin').map((s) => s.number), contains(36));
    expect(q.search('segala puji', 'id').map((a) => a.ref), contains('1:2'));
    expect(q.search('Lord of the worlds', 'en'), isNotEmpty);
    expect(q.search('الحمد لله', 'id'), isNotEmpty);
  });

  test('dua and dhikr references exist', () {
    for (final d in quranDuas) {
      expect(d.to, lessThanOrEqualTo(q.surahs[d.surah - 1].count));
    }
    expect(q.at(2, 201).en, contains('good'));
  });
}
