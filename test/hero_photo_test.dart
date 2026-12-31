import 'package:flutter_test/flutter_test.dart';
import 'package:quranly/features/prayer_times/cities.dart';
import 'package:quranly/features/prayer_times/hero_photo.dart';
import 'package:quranly/features/prayer_times/place_name.dart';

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
  test('does not take a neighbour, a disaster, or a word that only contains the name', () {
    final a = _answer([
      ('Masjid Agung Pasaman Barat', 2000, 1500, 'CC BY 4.0'),
      ('Masjid terendam banjir Pasaman', 2000, 1500, 'CC BY 4.0'),
      ('Masjid beragam', 2000, 1500, 'CC BY 4.0'),
    ]);
    expect(pickPhoto(a, 'Pasaman'), isNull);
    expect(pickPhoto(a, 'Agam'), isNull);
    expect(pickPhoto(a, 'Pasaman Barat')!.name, 'Masjid Agung Pasaman Barat');
  });
  test('without a mosque, takes a view of the town', () {
    final a = _answer([('Peta pantai Kendari', 2000, 1500, 'CC BY 4.0'), ('Teluk dan jembatan Kendari', 2000, 1500, 'CC BY 4.0')]);
    expect(pickPhoto(a, 'Kendari'), isNull);
    expect(pickPhoto(a, 'Kendari', kind: PhotoKind.scenery)!.name, 'Teluk dan jembatan Kendari');
  });
  test('turns geocoder answers into the listed kabupaten or kota', () {
    expect(matchRegion('Kabupaten Gowa', -5.2, 119.45), 'Kab. Gowa');
    expect(matchRegion('Gowa Regency', -5.2, 119.45), 'Kab. Gowa');
    expect(matchRegion('Kota Bandung', -6.9, 107.6), 'Kota Bandung');
    expect(matchRegion('Kabupaten Bandung', -6.9, 107.6), 'Kab. Bandung');
    expect(matchRegion('Kabupaten Kotabaru', -3.0, 116.0), 'Kab. Kotabaru');
    expect(matchRegion('Makkah', 21.4, 39.8), isNull);
  });
  test('fallback alternates Nabawi and Al-Aqsa', () {
    expect(fallbackPhoto(DateTime(2026, 1, 1)).name, contains('Nabawi'));
    expect(fallbackPhoto(DateTime(2026, 1, 2)).name, contains('Aqsa'));
  });
}
