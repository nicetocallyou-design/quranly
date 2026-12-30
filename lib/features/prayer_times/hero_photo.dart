import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'cities.dart';

/// A mosque photo on Wikimedia Commons, with the credit its licence requires.
typedef HeroPhoto = ({Uri url, String name, String credit});

double _km(double aLat, double aLng, double bLat, double bLng) {
  const rad = pi / 180;
  final h = pow(sin((bLat - aLat) * rad / 2), 2) + cos(aLat * rad) * cos(bLat * rad) * pow(sin((bLng - aLng) * rad / 2), 2);
  return 12742 * asin(sqrt(h));
}

/// The kabupaten or kota whose centre is closest; null outside Indonesia.
(String, String, double, double)? nearestRegion(double lat, double lng) {
  final best = cities.reduce((a, b) => _km(lat, lng, a.$3, a.$4) <= _km(lat, lng, b.$3, b.$4) ? a : b);
  return _km(lat, lng, best.$3, best.$4) <= 200 ? best : null;
}

HeroPhoto _commons(String file, String name, String credit) =>
    (url: Uri.https('commons.wikimedia.org', '/wiki/Special:FilePath/$file', {'width': '960'}), name: name, credit: credit);

/// Hand-picked photos, used close to these mosques instead of searching.
final _picked = <(double, double, HeroPhoto)>[
  (-5.135, 119.423, _commons('Masjid_Al-Markaz_Al-Islami_Makassar.jpg', 'Masjid Al-Markaz, Makassar', 'Si Gam (Nabil Berri) · CC BY-SA 4.0')),
  (-6.170, 106.831, _commons('Masjid_Istiqlal_Jakarta.jpg', 'Masjid Istiqlal, Jakarta', 'AR El Syarif · CC BY-SA 4.0')),
  (-7.336, 112.715, _commons('Masjid_Nasional_Al-Akbar_Surabaya-26.jpg', 'Masjid Al-Akbar, Surabaya', 'Indonesiagood · CC BY 4.0')),
  (3.575, 98.687, _commons('Masjid_Raya_Al_Mashun_Medan.jpg', 'Masjid Raya Al-Mashun, Medan', 'Herusutimbul · CC BY-SA 4.0')),
  (5.554, 95.317, _commons('Meuseujid_Raya_Baiturrahman,_Aceh.jpg', 'Masjid Raya Baiturrahman, Banda Aceh', 'Si Gam · CC BY-SA 3.0')),
];

/// Nabawi and Al-Aqsa on alternate days, for places without a photo.
HeroPhoto fallbackPhoto(DateTime now) => now.difference(DateTime(2026)).inDays.isEven
    ? _commons('Al_Masjid_an_Nabawi.jpg', 'Masjid Nabawi, Madinah', 'Aymanzaid2 · CC BY-SA 4.0')
    : _commons('Jerusalem-2013-Temple_Mount-Al-Aqsa_Mosque_(NE_exposure).jpg', 'Masjid Al-Qibli, Al-Aqsa', 'Godot13 · CC BY-SA 4.0');

final _mosque = RegExp('masjid|mesjid|meuseujid|mosque', caseSensitive: false);
final _archive = RegExp('tropenmuseum|kitlv|collectie|map of|peta |denah|logo', caseSensitive: false);
String _plain(Object? html) => '${html ?? ''}'.replaceAll(RegExp('<[^>]*>'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Picks a photo out of a Commons API answer: a freely licensed landscape JPEG of a mosque
/// which, when [place] is given, mentions that place in its title or categories.
HeroPhoto? pickPhoto(Map<String, dynamic> response, String? place) {
  final pages = ((response['query']?['pages'] as Map?)?.values.toList() ?? [])..sort((a, b) => ((a['index'] ?? 0) as int).compareTo((b['index'] ?? 0) as int));
  HeroPhoto? first;
  for (final page in pages) {
    final info = (page['imageinfo'] as List?)?.firstOrNull as Map?;
    if (info == null || info['mime'] != 'image/jpeg' || info['thumburl'] == null) continue;
    final w = info['width'] as int, h = info['height'] as int;
    if (w < 800 || w < h * 1.1 || w > h * 2.6) continue;
    final meta = info['extmetadata'] as Map? ?? {};
    final title = '${page['title']}'.replaceFirst('File:', '').replaceFirst(RegExp(r'\.jpe?g$', caseSensitive: false), '').replaceAll('_', ' ');
    final about = '$title|${meta['Categories']?['value'] ?? ''}'.toLowerCase();
    final licence = _plain(meta['LicenseShortName']?['value']);
    if (!_mosque.hasMatch(title) || _archive.hasMatch(about)) continue;
    if (place != null && !about.contains(place.toLowerCase())) continue;
    if (!licence.startsWith('CC') && !licence.startsWith('Public domain')) continue;
    var author = _plain(meta['Artist']?['value']);
    if (author.isEmpty) author = 'Wikimedia Commons';
    if (author.length > 40) author = '${author.substring(0, 39)}…';
    final photo = (url: Uri.parse(info['thumburl'] as String), name: title, credit: '$author · $licence');
    // A great mosque (Agung, Raya) represents a town better than the first hit.
    if (RegExp(r'\b(agung|raya|great|grand)\b', caseSensitive: false).hasMatch(title)) return photo;
    first ??= photo;
  }
  return first;
}

Future<HttpClientResponse> _get(HttpClient client, Uri url) async =>
    (await client.getUrl(url)).close().timeout(const Duration(seconds: 20));

HttpClient photoClient() => HttpClient()
  ..connectionTimeout = const Duration(seconds: 10)
  ..userAgent = 'QURANLY/1.0 (https://github.com/nicetocallyou-design/quranly)'; // Wikimedia asks for one

/// The photo for a location: a picked one nearby, else a search for the town's mosque,
/// else any mosque photographed within 10 km. Null means nothing suitable exists.
Future<HeroPhoto?> findPhoto(HttpClient client, double lat, double lng) async {
  for (final (pLat, pLng, photo) in _picked) {
    if (_km(lat, lng, pLat, pLng) <= 30) return photo;
  }
  final region = nearestRegion(lat, lng);
  final place = region?.$1.replaceFirst(RegExp(r'^(Kab\.|Kota) '), '');
  Future<HeroPhoto?> query(Map<String, String> generator, String? mustMention) async {
    final url = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query', 'format': 'json', 'prop': 'imageinfo', 'iiprop': 'url|size|mime|extmetadata', 'iiurlwidth': '960',
      'iiextmetadatafilter': 'Artist|LicenseShortName|Categories', ...generator,
    });
    final response = await _get(client, url);
    if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: url);
    return pickPhoto(jsonDecode(await response.transform(utf8.decoder).join()) as Map<String, dynamic>, mustMention);
  }

  if (place != null) {
    final found = await query({'generator': 'search', 'gsrsearch': 'masjid $place filetype:bitmap', 'gsrnamespace': '6', 'gsrlimit': '30'}, place);
    if (found != null) return found;
  }
  return query({'generator': 'geosearch', 'ggscoord': '$lat|$lng', 'ggsradius': '10000', 'ggsnamespace': '6', 'ggslimit': '100'}, null);
}

typedef HeroImage = ({File file, String name, String credit});

/// The photo for a location and day, cached after the first download. Null while offline.
final heroImage = FutureProvider.autoDispose.family<HeroImage?, ({double? lat, double? lng, int day})>((ref, at) async {
  final client = photoClient();
  try {
    final dir = (await getTemporaryDirectory()).path;
    Future<HeroImage?> load(String key, Future<HeroPhoto?> Function() find) async {
      final file = File('$dir/mosque-$key.jpg'), note = File('$dir/mosque-$key.json');
      if (await file.exists() && await note.exists()) {
        final m = jsonDecode(await note.readAsString()) as Map<String, dynamic>;
        return (file: file, name: m['name'] as String, credit: m['credit'] as String);
      }
      final photo = await find();
      if (photo == null) return null;
      final response = await _get(client, photo.url);
      if (response.statusCode != 200 || response.headers.contentType?.mimeType != 'image/jpeg') return null;
      final part = File('${file.path}.part');
      await response.pipe(part.openWrite()); // renamed only when complete, so a cut download is never shown
      await note.writeAsString(jsonEncode({'name': photo.name, 'credit': photo.credit}));
      await part.rename(file.path);
      return (file: file, name: photo.name, credit: photo.credit);
    }

    HeroImage? local;
    if (at.lat != null && at.lng != null) {
      try {
        local = await load('${at.lat!.toStringAsFixed(2)}_${at.lng!.toStringAsFixed(2)}', () => findPhoto(client, at.lat!, at.lng!));
      } catch (_) {} // fall through to the fallback, which may already be cached
    }
    final now = DateTime(2026).add(Duration(days: at.day));
    return local ?? await load('fallback${at.day.isEven}', () async => fallbackPhoto(now));
  } catch (_) {
    return null; // the card stays plain green
  } finally {
    client.close();
  }
});
