import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/prayer_times/cities.dart';
import 'package:quranly/features/prayer_times/hero_photo.dart';

Map<String, dynamic> _answer(List<(String, int, int, String)> files) => {
      'query': {
        'pages': {
          for (final (i, f) in files.indexed)
            '$i': {
              'title': 'File:${f.$1}.jpg',
              'index': i,
              'imageinfo': [
                {'mime': 'image/jpeg', 'thumburl': 'https://x/$i.jpg', 'width': f.$2, 'height': f.$3, 'extmetadata': {'LicenseShortName': {'value': f.$4}, 'Artist': {'value': '<a>Budi</a>'}}}
              ],
            }
        }
      }
    };

void main() {
  test('every kabupaten and kota is listed and finds itself', () {
    expect(cities.length, 514);
    expect(nearestRegion(-5.14, 119.41)!.$1, 'Kota Makassar');
    expect(nearestRegion(21.42, 39.82), isNull); // Makkah
  });
  test('picks a licensed landscape mosque of that town, preferring the great mosque', () {
    final a = _answer([
      ('Pasar Palopo', 2000, 1500, 'CC BY 4.0'),
      ('Masjid Palopo tegak', 1500, 2000, 'CC BY 4.0'),
      ('Masjid Palopo tanpa lisensi', 2000, 1500, 'Fair use'),
      ('Masjid Jami Palopo', 2000, 1500, 'CC BY-SA 4.0'),
      ('Masjid Agung Palopo', 2000, 1500, 'CC BY-SA 4.0'),
    ]);
    final p = pickPhoto(a, 'Palopo')!;
    expect(p.name, 'Masjid Agung Palopo');
    expect(p.credit, 'Budi · CC BY-SA 4.0');
    expect(pickPhoto(a, 'Kendari'), isNull);
  });
  test('fallback alternates Nabawi and Al-Aqsa', () {
    expect(fallbackPhoto(DateTime(2026, 1, 1)).name, contains('Nabawi'));
    expect(fallbackPhoto(DateTime(2026, 1, 2)).name, contains('Aqsa'));
  });
}
