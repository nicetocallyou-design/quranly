import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/qibla/qibla.dart';

void main() {
  test('qibla bearing matches published values', () {
    expect(qiblaBearing(-6.2088, 106.8456), closeTo(295.2, .5)); // Jakarta
    expect(qiblaBearing(51.5074, -.1278), closeTo(119.0, .5)); // London
    expect(qiblaBearing(40.7128, -74.0060), closeTo(58.5, .5)); // New York
  });
  test('turn is the shortest way round', () {
    expect(turnTo(350, 10), 20);
    expect(turnTo(10, 350), -20);
    expect(turnTo(295, 295), 0);
  });
}
