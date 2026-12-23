import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/data/quran_repository.dart';
import 'package:quranly/domain/journey.dart';

void main() {
  final q = Quran.parse(File('assets/quran/quran.json').readAsStringSync());
  final start = DateTime(2026, 3, 1);
  List<int> juz(int j) => [for (var i = q.juzStart(j); i < q.juzEnd(j); i++) i];

  test('on schedule, day N is exactly juz N', () {
    for (var day = 1; day <= 30; day++) {
      final read = {for (var j = 1; j < day; j++) for (final p in juz(j)) p: dayKey(addDays(start, j - 1))};
      final plan = buildPlan(q, read: read, start: start, today: addDays(start, day - 1));
      expect(plan.target.positions, juz(day), reason: 'day $day');
      expect(plan.behind, isFalse);
    }
  });

  test('four sessions cover the portion with no gaps and similar size', () {
    final plan = buildPlan(q, read: {}, start: start, today: start);
    expect(plan.sessions.expand((s) => s.positions), plan.target.positions);
    for (final s in plan.sessions) {
      final w = s.positions.fold(0.0, (a, p) => a + q.weight(p));
      expect(w, closeTo(.25, .05));
    }
  });

  test('missed days are redistributed, nothing is auto-completed', () {
    final plan = buildPlan(q, read: {}, start: start, today: addDays(start, 10));
    expect(plan.behind, isTrue);
    expect(plan.done, 0);
    final w = plan.target.positions.fold(0.0, (a, p) => a + q.weight(p));
    expect(w, closeTo(30 / 20, .05));
  });

  test('two khatam in 30 days means two juz a day', () {
    final plan = buildPlan(q, read: {}, start: start, today: start, khatam: 2);
    expect(plan.target.positions, [...juz(1), ...juz(2)]);
    expect(plan.total, 60);
  });

  test('finished plan has no target and 100 percent', () {
    final read = {for (var p = 0; p < 6236; p++) p: '2026-03-01'};
    final plan = buildPlan(q, read: read, start: start, today: addDays(start, 1));
    expect(plan.finished, isTrue);
    expect(plan.percent, closeTo(100, 1e-6));
    expect(plan.estimate, isNull);
    expect(completedJuz(q, read, 0).length, 30);
    expect(completedPages(q, read, 1), 604);
  });

  test('streaks', () {
    final s = streaks(['2026-03-01', '2026-03-02', '2026-03-03', '2026-03-07', '2026-03-08'], DateTime(2026, 3, 9));
    expect(s.current, 2);
    expect(s.longest, 3);
    expect(streaks(['2026-03-01'], DateTime(2026, 3, 9)).current, 0);
  });
}
