import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/prayer_times/hero_photo.dart';

void main() {
  final day = DateTime(2026, 1, 1), next = DateTime(2026, 1, 2);
  test('nearby mosque follows the location', () {
    expect(heroPhoto(-5.148, 119.432, day).name, contains('Makassar'));
    expect(heroPhoto(-6.595, 106.816, day).name, contains('Jakarta')); // Bogor
    expect(heroPhoto(5.55, 95.32, day).name, contains('Aceh'));
  });
  test('far away or unknown alternates Nabawi and Al-Aqsa', () {
    expect(heroPhoto(-8.65, 115.22, day).name, contains('Nabawi')); // Denpasar
    expect(heroPhoto(-8.65, 115.22, next).name, contains('Aqsa'));
    expect(heroPhoto(null, null, day).name, contains('Nabawi'));
  });
}
