import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// A mosque photo for the prayer card, loaded from Wikimedia Commons so it adds nothing to the APK. Credits: docs/DATA_SOURCES.md and the in-app sources list.
typedef HeroPhoto = ({String file, String name, double? lat, double? lng});

const _local = <HeroPhoto>[
  (file: 'Masjid_Al-Markaz_Al-Islami_Makassar.jpg', name: 'Masjid Al-Markaz, Makassar', lat: -5.135, lng: 119.423),
  (file: 'Masjid_Istiqlal_Jakarta.jpg', name: 'Masjid Istiqlal, Jakarta', lat: -6.170, lng: 106.831),
  (file: 'Masjid_Nasional_Al-Akbar_Surabaya-26.jpg', name: 'Masjid Al-Akbar, Surabaya', lat: -7.336, lng: 112.715),
  (file: 'Masjid_Raya_Al_Mashun_Medan.jpg', name: 'Masjid Raya Al-Mashun, Medan', lat: 3.575, lng: 98.687),
  (file: 'Meuseujid_Raya_Baiturrahman,_Aceh.jpg', name: 'Masjid Raya Baiturrahman, Banda Aceh', lat: 5.554, lng: 95.317),
];
const _nabawi = (file: 'Al_Masjid_an_Nabawi.jpg', name: 'Masjid Nabawi, Madinah', lat: null, lng: null);
const _aqsa = (file: 'Jerusalem-2013-Temple_Mount-Al-Aqsa_Mosque_(NE_exposure).jpg', name: 'Masjid Al-Qibli, Al-Aqsa', lat: null, lng: null);

/// Further than this and a mosque no longer counts as "where you are".
const _radiusKm = 100;

double _km(double aLat, double aLng, double bLat, double bLng) {
  const rad = pi / 180;
  final h = pow(sin((bLat - aLat) * rad / 2), 2) + cos(aLat * rad) * cos(bLat * rad) * pow(sin((bLng - aLng) * rad / 2), 2);
  return 12742 * asin(sqrt(h));
}

/// The nearest mosque within reach of the location; otherwise Nabawi and Al-Aqsa on alternate days.
HeroPhoto heroPhoto(double? lat, double? lng, DateTime now) {
  if (lat != null && lng != null) {
    HeroPhoto? best;
    var bestKm = double.infinity;
    for (final p in _local) {
      final d = _km(lat, lng, p.lat!, p.lng!);
      if (d < bestKm) (best, bestKm) = (p, d);
    }
    if (bestKm <= _radiusKm) return best!;
  }
  return now.difference(DateTime(2026)).inDays.isEven ? _nabawi : _aqsa;
}

Uri heroPhotoUrl(HeroPhoto p) => Uri.https('commons.wikimedia.org', '/wiki/Special:FilePath/${p.file}', {'width': '960'});

/// The photo from the cache folder, downloaded on first use. Null while offline and not cached yet.
final heroPhotoFile = FutureProvider.autoDispose.family<File?, HeroPhoto>((ref, photo) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..userAgent = 'QURANLY/1.0 (https://github.com/nicetocallyou-design/quranly)'; // Wikimedia asks for one
  try {
    final file = File('${(await getTemporaryDirectory()).path}/mosque-${photo.file.hashCode}.jpg');
    if (await file.exists()) return file;
    final response = await (await client.getUrl(heroPhotoUrl(photo))).close().timeout(const Duration(seconds: 20));
    if (response.statusCode != 200 || response.headers.contentType?.mimeType != 'image/jpeg') return null;
    final part = File('${file.path}.part');
    await response.pipe(part.openWrite()); // renamed only when complete, so a cut download is never shown
    return await part.rename(file.path);
  } catch (_) {
    return null; // the card stays plain green
  } finally {
    client.close();
  }
});
