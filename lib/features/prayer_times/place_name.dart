import 'package:geocoding/geocoding.dart';

import 'cities.dart';
import 'hero_photo.dart';

/// Shown only when a position has no name at all; coordinates are never shown.
const unnamedPlace = 'Lokasi saya';

/// The entry of [cities] for an administrative name from the phone's geocoder, such as
/// "Kabupaten Gowa", "Gowa Regency" or "Kota Makassar". Null when it is not in the list.
String? matchRegion(String admin, double lat, double lng) {
  final types = RegExp(r'\b(kabupaten|kab\.|regency|kota|city|administrasi|administrative)(?=\s|$)');
  final lower = admin.toLowerCase();
  final bare = lower.replaceAll(types, '').replaceAll(RegExp(r'\s+'), ' ').trim();
  var found = cities.where((c) => c.$1.replaceFirst(RegExp(r'^(Kab\.|Kota) '), '').toLowerCase() == bare).toList();
  if (found.length > 1) {
    // A kota and a kabupaten often share a name; the type in the answer tells them apart.
    final kab = RegExp(r'\b(kabupaten|regency)\b|\bkab\.').hasMatch(lower), kota = RegExp(r'\b(kota|city)\b').hasMatch(lower);
    final typed = found.where((c) => kab ? c.$1.startsWith('Kab.') : kota && c.$1.startsWith('Kota')).toList();
    if (typed.isNotEmpty) found = typed;
  }
  if (found.isEmpty) return null;
  double far((String, String, double, double) c) => (c.$3 - lat) * (c.$3 - lat) + (c.$4 - lng) * (c.$4 - lng);
  return found.reduce((a, b) => far(a) <= far(b) ? a : b).$1;
}

/// The name to show for a position: what the phone's geocoder says (needs internet), else the
/// nearest kabupaten or kota.
Future<String> placeName(double lat, double lng) async {
  String? locality;
  try {
    await setLocaleIdentifier('id_ID');
    for (final mark in await placemarkFromCoordinates(lat, lng).timeout(const Duration(seconds: 8))) {
      final admin = mark.subAdministrativeArea ?? '';
      if (admin.isEmpty) continue;
      locality ??= admin;
      final match = matchRegion(admin, lat, lng);
      if (match != null) return match;
    }
  } catch (_) {} // offline or no geocoder on this phone
  return nearestRegion(lat, lng)?.$1 ?? locality ?? unnamedPlace;
}
