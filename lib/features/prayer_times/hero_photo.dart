import 'dart:math';

/// A mosque photo for the prayer card. Credits: docs/DATA_SOURCES.md and the in-app sources list.
typedef HeroPhoto = ({String asset, String name, double? lat, double? lng});

const _local = <HeroPhoto>[
  (asset: 'assets/photos/makassar.jpg', name: 'Masjid Al-Markaz, Makassar', lat: -5.135, lng: 119.423),
  (asset: 'assets/photos/jakarta.jpg', name: 'Masjid Istiqlal, Jakarta', lat: -6.170, lng: 106.831),
  (asset: 'assets/photos/surabaya.jpg', name: 'Masjid Al-Akbar, Surabaya', lat: -7.336, lng: 112.715),
  (asset: 'assets/photos/medan.jpg', name: 'Masjid Raya Al-Mashun, Medan', lat: 3.575, lng: 98.687),
  (asset: 'assets/photos/aceh.jpg', name: 'Masjid Raya Baiturrahman, Banda Aceh', lat: 5.554, lng: 95.317),
];
const _nabawi = (asset: 'assets/photos/nabawi.jpg', name: 'Masjid Nabawi, Madinah', lat: null, lng: null);
const _aqsa = (asset: 'assets/photos/aqsa.jpg', name: 'Masjid Al-Qibli, Al-Aqsa', lat: null, lng: null);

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
