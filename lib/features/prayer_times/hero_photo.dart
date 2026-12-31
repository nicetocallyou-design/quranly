import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'cities.dart';

/// A photo on Wikimedia Commons, with the credit its licence requires.
/// [source] says which search step found it.
typedef HeroPhoto = ({Uri url, String name, String credit, String source});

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

HeroPhoto _commons(String file, String name, String credit) => (
      url: Uri.https('commons.wikimedia.org', '/wiki/Special:FilePath/$file', {'width': '960'}),
      name: name,
      credit: credit,
      source: 'picked',
    );

/// Hand-picked photos for these cities, used instead of searching.
final _picked = <String, HeroPhoto>{
  'Kota Makassar': _commons('Masjid_Al-Markaz_Al-Islami_Makassar.jpg', 'Masjid Al-Markaz, Makassar', 'Si Gam (Nabil Berri) · CC BY-SA 4.0'),
  'Kota Jakarta Pusat': _commons('Masjid_Istiqlal_Jakarta.jpg', 'Masjid Istiqlal, Jakarta', 'AR El Syarif · CC BY-SA 4.0'),
  'Kota Surabaya': _commons('Masjid_Nasional_Al-Akbar_Surabaya-26.jpg', 'Masjid Al-Akbar, Surabaya', 'Indonesiagood · CC BY 4.0'),
  'Kota Medan': _commons('Masjid_Raya_Al_Mashun_Medan.jpg', 'Masjid Raya Al-Mashun, Medan', 'Herusutimbul · CC BY-SA 4.0'),
  'Kota Banda Aceh': _commons('Meuseujid_Raya_Baiturrahman,_Aceh.jpg', 'Masjid Raya Baiturrahman, Banda Aceh', 'Si Gam · CC BY-SA 3.0'),
};

/// Nabawi and Al-Aqsa on alternate days, for places without a photo.
HeroPhoto fallbackPhoto(DateTime now) => now.difference(DateTime(2026)).inDays.isEven
    ? _commons('Al_Masjid_an_Nabawi.jpg', 'Masjid Nabawi, Madinah', 'Aymanzaid2 · CC BY-SA 4.0')
    : _commons('Jerusalem-2013-Temple_Mount-Al-Aqsa_Mosque_(NE_exposure).jpg', 'Masjid Al-Qibli, Al-Aqsa', 'Godot13 · CC BY-SA 4.0');

final _mosque = RegExp('masjid|mesjid|meuseujid|mosque', caseSensitive: false);
final _great = RegExp(r'\b(agung|raya|great|grand)\b', caseSensitive: false);
final _scenery = RegExp(
    'pemandangan|panorama|landscape|skyline|pantai|beach|gunung|mount|danau|lake|alun.?alun|kantor bupati|kantor wali ?kota|'
    r'pendopo|tugu|monumen|jembatan|bridge|air terjun|waterfall|pelabuhan|harbou?r|\bbukit\b|sungai|river|\btaman\b|gerbang|sawah|'
    r'pulau|island|bandara|airport|rumah adat|istana|keraton|benteng|\bfort\b|\bview\b',
    caseSensitive: false);
// Archive scans, maps and emblems, and pictures of disasters or ceremonies, do not belong on the card.
final _unwanted = RegExp(
    r'tropenmuseum|kitlv|collectie|\bmaps?\b|\bpeta\b|denah|locator|\blogo\b|lambang|coat of arms|'
    r'banjir|terendam|gempa|kebakaran|longsor|tsunami|korban|reruntuhan|potret|pelantikan|upacara|rapat|rsud|rumah sakit|\bmall\b',
    caseSensitive: false);
String _plain(Object? html) => '${html ?? ''}'.replaceAll(RegExp('<[^>]*>'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

String _bare(String region) => region.replaceFirst(RegExp(r'^(Kab\.|Kota) '), '');

/// Whether [text] names [place] itself, not a neighbour such as "Pasaman Barat" for "Pasaman".
bool _mentions(String text, String place) {
  final p = place.toLowerCase();
  bool word(String w) => RegExp('\\b${RegExp.escape(w)}\\b').hasMatch(text);
  return word(p) && !cities.map((c) => _bare(c.$1).toLowerCase()).any((o) => o != p && o.contains(p) && word(o));
}

enum PhotoKind {
  /// A mosque, naming the place when one is given.
  mosque,

  /// A landmark or view naming the place.
  scenery,

  /// An illustration of the place's own Wikipedia article: a mosque, a view, or anything naming it.
  article,
}

/// Picks a photo out of a MediaWiki API answer: a freely licensed landscape JPEG of the [kind] wanted.
HeroPhoto? pickPhoto(Map<String, dynamic> response, String? place, {PhotoKind kind = PhotoKind.mosque, String source = ''}) {
  final pages = ((response['query']?['pages'] as Map?)?.values.toList() ?? [])..sort((a, b) => ((a['index'] ?? 0) as int).compareTo((b['index'] ?? 0) as int));
  HeroPhoto? best;
  var bestScore = -1;
  for (final page in pages) {
    final info = (page['imageinfo'] as List?)?.firstOrNull as Map?;
    if (info == null || info['mime'] != 'image/jpeg' || info['thumburl'] == null) continue;
    final w = info['width'] as int, h = info['height'] as int;
    if (w < 800 || w < h * 1.1 || w > h * 2.6) continue;
    final meta = info['extmetadata'] as Map? ?? {};
    final title = '${page['title']}'.replaceFirst(RegExp('^[^:]+:'), '').replaceFirst(RegExp(r'\.jpe?g$', caseSensitive: false), '').replaceAll('_', ' ');
    final about = '$title|${meta['Categories']?['value'] ?? ''}'.toLowerCase();
    final licence = _plain(meta['LicenseShortName']?['value']);
    if (_unwanted.hasMatch(about)) continue;
    if (!licence.startsWith('CC') && !licence.startsWith('Public domain')) continue;
    final mosque = _mosque.hasMatch(title), scenery = _scenery.hasMatch(title), named = place == null || _mentions(about, place);
    final wanted = switch (kind) {
      PhotoKind.mosque => mosque && named,
      PhotoKind.scenery => scenery && named,
      PhotoKind.article => mosque || scenery || (place != null && named),
    };
    if (!wanted) continue;
    // A great mosque (Agung, Raya) represents a town better than the first hit.
    final score = mosque ? (_great.hasMatch(title) ? 3 : 2) : (scenery ? 1 : 0);
    if (score <= bestScore) continue;
    var author = _plain(meta['Artist']?['value']);
    if (author.isEmpty) author = 'Wikimedia Commons';
    if (author.length > 40) author = '${author.substring(0, 39)}…';
    best = (url: Uri.parse(info['thumburl'] as String), name: title, credit: '$author · $licence', source: source);
    bestScore = score;
  }
  return best;
}

Future<HttpClientResponse> _get(HttpClient client, Uri url) async =>
    (await client.getUrl(url)).close().timeout(const Duration(seconds: 20));

HttpClient photoClient() => HttpClient()
  ..connectionTimeout = const Duration(seconds: 10)
  ..userAgent = 'QURANLY/1.0 (https://github.com/nicetocallyou-design/quranly)'; // Wikimedia asks for one

/// The photo for a location, trying from the closest match outwards: the town's mosque, a mosque
/// within 10 km, a picture from the town's Wikipedia article, a view of the town, a great
/// mosque of the province, then the closest neighbouring town. Null means nothing suitable exists.
Future<HeroPhoto?> findPhoto(HttpClient client, double lat, double lng, {String? name}) async {
  // The named town wins over the nearest one, so the photo matches the label on the card.
  final region = cities.where((c) => c.$1 == name).firstOrNull ?? nearestRegion(lat, lng);
  if (region != null && _picked.containsKey(region.$1)) return _picked[region.$1];
  Future<HeroPhoto?> query(String source, Map<String, String> generator, String? place,
      {PhotoKind kind = PhotoKind.mosque, String host = 'commons.wikimedia.org'}) async {
    final url = Uri.https(host, '/w/api.php', {
      'action': 'query', 'format': 'json', 'prop': 'imageinfo', 'iiprop': 'url|size|mime|extmetadata', 'iiurlwidth': '960',
      'iiextmetadatafilter': 'Artist|LicenseShortName|Categories', ...generator,
    });
    final response = await _get(client, url);
    if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: url);
    return pickPhoto(jsonDecode(await response.transform(utf8.decoder).join()) as Map<String, dynamic>, place, kind: kind, source: source);
  }

  Map<String, String> search(String words) =>
      {'generator': 'search', 'gsrsearch': '$words filetype:bitmap', 'gsrnamespace': '6', 'gsrlimit': '30'};
  final nearby = {'generator': 'geosearch', 'ggscoord': '$lat|$lng', 'ggsradius': '10000', 'ggsnamespace': '6', 'ggslimit': '100'};

  if (region == null) return query('nearby', nearby, null);
  final place = _bare(region.$1);
  final province = region.$2.replaceFirst(RegExp('^Daerah (Khusus Ibukota|Istimewa) '), '');
  Future<HeroPhoto?> mosque((String, String, double, double) r, String source) =>
      query(source, search('masjid ${_bare(r.$1)}'), _bare(r.$1));
  Future<HeroPhoto?> article((String, String, double, double) r, String source) => query(
      source, {'generator': 'images', 'titles': r.$1.replaceFirst('Kab. ', 'Kabupaten '), 'redirects': '1', 'gimlimit': '100'}, _bare(r.$1),
      kind: PhotoKind.article, host: 'id.wikipedia.org');

  final own = await mosque(region, 'mosque') ??
      await query('nearby', nearby, null) ??
      await article(region, 'article') ??
      await query('scenery', search(place), place, kind: PhotoKind.scenery) ??
      await query('province', search('masjid raya $province'), province);
  if (own != null) return own;
  // Nothing of this town is on Commons: show the closest neighbour, whose name the card displays.
  final neighbours = cities.where((c) => c.$1 != region.$1).toList()
    ..sort((a, b) => _km(region.$3, region.$4, a.$3, a.$4).compareTo(_km(region.$3, region.$4, b.$3, b.$4)));
  for (final other in neighbours.take(4)) {
    final found = await mosque(other, 'neighbour') ?? await article(other, 'neighbour');
    if (found != null) return found;
  }
  return null;
}

typedef HeroImage = ({File file, String name, String credit});

/// The photo for a location and day, cached after the first download. Null while offline.
final heroImage = FutureProvider.autoDispose.family<HeroImage?, ({double? lat, double? lng, String? place, int day})>((ref, at) async {
  final client = photoClient();
  try {
    final dir = (await getTemporaryDirectory()).path;
    Future<HeroImage?> load(String key, Future<HeroPhoto?> Function() find) async {
      final file = File('$dir/hero2-$key.jpg'), note = File('$dir/hero2-$key.json');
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
        local = await load('${at.lat!.toStringAsFixed(2)}_${at.lng!.toStringAsFixed(2)}_${at.place}', () => findPhoto(client, at.lat!, at.lng!, name: at.place));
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
