import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/ramadan/ramadan_countdown.dart';

void main() {
  final days = [for (var i = 0; i < 30; i++) DateTime(2027, 2, 8 + i)];
  Map<String, DateTime> day(int m, int d) => {'imsak': DateTime(2027, m, d, 4, 40), 'maghrib': DateTime(2027, m, d, 18, 20)};

  test('counts days before Ramadan, and stays quiet when it is far off', () {
    expect(ramadanCountdown(days, const [], DateTime(2026, 12, 25, 23))!.daysLeft, 45);
    expect(ramadanCountdown(days, const [], DateTime(2027, 2, 7, 20))!.daysLeft, 1);
    expect(ramadanCountdown(days, const [], DateTime(2026, 10, 1)), isNull);
  });

  test('during Ramadan counts to the next imsak or iftar', () {
    final times = [day(2, 10), day(2, 11)];
    expect(ramadanCountdown(days, times, DateTime(2027, 2, 10, 3))!.event, 'imsak');
    expect(ramadanCountdown(days, times, DateTime(2027, 2, 10, 12))!.event, 'maghrib');
    expect(ramadanCountdown(days, times, DateTime(2027, 2, 10, 20))!.at, DateTime(2027, 2, 11, 4, 40));
  });

  test('nothing after the last iftar', () {
    expect(ramadanCountdown(days, [day(3, 9), day(3, 10)], DateTime(2027, 3, 9, 19)), isNull);
  });
}
