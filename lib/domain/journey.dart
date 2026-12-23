/// Pure reading-plan arithmetic. Unit of work: juz (every juz weighs 1.0).
library;

import '../data/quran_repository.dart';

String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int daysBetween(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// A contiguous-in-reading-order set of positions. A position is `cycle * 6236 + ayahIndex`.
class Segment {
  const Segment(this.positions);
  final List<int> positions;
  bool get isEmpty => positions.isEmpty;
  bool isDone(Map<int, String> read) => positions.isNotEmpty && positions.every(read.containsKey);
}

class Plan {
  Plan({required this.day, required this.totalDays, required this.total, required this.done, required this.target, required this.sessions, required this.behind, required this.estimate});
  /// 1-based day of the challenge (may exceed [totalDays], or be 0 before the start).
  final int day, totalDays;
  final double total, done;
  final Segment target;
  final List<Segment> sessions;
  final bool behind;
  final DateTime? estimate;
  double get percent => total == 0 ? 0 : (done / total * 100).clamp(0, 100).toDouble();
  bool get finished => done >= total - 1e-6;
  int get daysLeft => (totalDays - day + 1).clamp(0, totalDays);
}

Plan buildPlan(Quran q, {required Map<int, String> read, required DateTime start, required DateTime today, int khatam = 1, int days = 30, int sessionCount = 4}) {
  const eps = 1e-6;
  final n = q.ayahs.length;
  final total = 30.0 * khatam;
  final perDay = total / days;
  final key = dayKey(today);
  final day = daysBetween(start, today) + 1;
  var done = 0.0, before = 0.0;
  for (final e in read.entries) {
    if (e.key >= khatam * n) continue;
    final w = q.weight(e.key % n);
    done += w;
    if (e.value.compareTo(key) < 0) before += w;
  }
  final d = day < 1 ? 1 : day;
  final expectedBefore = (d - 1) * perDay;
  final behind = d > 1 && before < expectedBefore - eps;
  double amount;
  if (d > days) {
    amount = perDay;
  } else if (behind) {
    amount = (total - before) / (days - d + 1); // redistribute what is left
  } else {
    amount = d * perDay - before; // on schedule or ahead: only what today still needs
    if (amount < perDay * .25) amount = perDay; // read far ahead: offer the next portion
  }
  // Today's portion starts at the first position not read before today.
  final target = <int>[];
  var acc = 0.0;
  for (var p = 0; p < khatam * n && acc < amount - eps; p++) {
    final on = read[p];
    if (on != null && on.compareTo(key) < 0) continue;
    final w = q.weight(p % n);
    // Stop at the nearer side of the boundary so rounding never drags in a long verse.
    if (acc + w > amount + eps && (acc + w - amount) > (amount - acc)) break;
    target.add(p);
    acc += w;
  }
  final sessions = <Segment>[];
  var i = 0;
  var run = 0.0;
  for (var s = 1; s <= sessionCount; s++) {
    final part = <int>[];
    while (i < target.length && (s == sessionCount || run + q.weight(target[i] % n) / 2 <= acc * s / sessionCount)) {
      run += q.weight(target[i] % n);
      part.add(target[i++]);
    }
    sessions.add(Segment(part));
  }
  DateTime? estimate;
  final left = total - done;
  if (left > eps) {
    // Pace of the last seven days; fall back to the plan when there is no history.
    var recent = 0.0;
    var active = 0;
    final since = dayKey(addDays(today, -6));
    for (final e in read.entries) {
      if (e.value.compareTo(since) >= 0 && e.key < khatam * n) recent += q.weight(e.key % n);
    }
    active = d < 7 ? d : 7;
    final pace = recent > eps ? recent / active : perDay;
    estimate = addDays(day < 1 ? start : today, (left / pace - eps).ceil() - 1);
  }
  return Plan(day: day, totalDays: days, total: total, done: done, target: Segment(target), sessions: sessions, behind: behind, estimate: estimate);
}

/// Current and longest run of consecutive days that have any reading.
({int current, int longest}) streaks(Iterable<String> dayKeys, DateTime today) {
  final days = dayKeys.toSet().map(DateTime.parse).toList()..sort();
  var longest = 0, run = 0;
  DateTime? prev;
  for (final d in days) {
    run = prev != null && daysBetween(prev, d) == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
    prev = d;
  }
  final alive = prev != null && daysBetween(prev, today) <= 1;
  return (current: alive ? run : 0, longest: longest);
}

/// Juz numbers fully read within one khatam cycle.
Set<int> completedJuz(Quran q, Map<int, String> read, int cycle) => {
      for (var j = 1; j <= 30; j++)
        if (List.generate(q.juzEnd(j) - q.juzStart(j), (i) => cycle * q.ayahs.length + q.juzStart(j) + i).every(read.containsKey)) j,
    };

int completedPages(Quran q, Map<int, String> read, int khatam) {
  var count = 0;
  for (var c = 0; c < khatam; c++) {
    for (var p = 1; p <= 604; p++) {
      if (q.page(p).every((a) => read.containsKey(c * q.ayahs.length + a.index))) count++;
    }
  }
  return count;
}
