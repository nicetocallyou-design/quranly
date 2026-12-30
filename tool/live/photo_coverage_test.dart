// Asks Wikimedia Commons for every kabupaten and kota and reports which get a local photo.
// Not part of `flutter test`; run by .github/workflows/photo-coverage.yml.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/prayer_times/cities.dart';
import 'package:quranly/features/prayer_times/hero_photo.dart';

void main() {
  test('coverage', () async {
    HttpOverrides.global = null; // flutter_test blocks real requests otherwise
    final client = photoClient();
    var found = 0, none = 0, failed = 0;
    for (final (name, province, lat, lng) in cities) {
      try {
        final p = await findPhoto(client, lat, lng);
        p == null ? none++ : found++;
        print('PHOTO|$name|$province|${p?.name ?? '-'}|${p?.credit ?? '-'}');
      } catch (e) {
        failed++;
        print('PHOTO|$name|$province|ERROR $e|-');
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    client.close();
    print('TOTAL found=$found none=$none failed=$failed of ${cities.length}');
  }, timeout: const Timeout(Duration(minutes: 25)));
}
