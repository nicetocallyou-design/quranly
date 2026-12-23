import 'dart:convert';

class Surah {
  const Surah(this.number, this.arabic, this.latin, this.nameId, this.nameEn, this.type, this.count, this.first);
  final int number, count, first;
  final String arabic, latin, nameId, nameEn, type;
  String meaning(String lang) => lang == 'id' ? nameId : nameEn;
}

class Ayah {
  const Ayah(this.index, this.surah, this.number, this.juz, this.page, this.arabic, this.id, this.en, this.latin);
  /// Position 0..6235 in mushaf order.
  final int index;
  final int surah, number, juz, page;
  final String arabic, id, en, latin;
  String translation(String lang) => lang == 'id' ? id : en;
  String get ref => '$surah:$number';
}

/// The dataset writes open tanween with the Tanzil code points; Amiri Quran expects the Unicode 8.0 ones.
/// Display-only: copy, share and storage keep the source text.
String displayArabic(String s) => s.replaceAll('\u0657', '\u08F0').replaceAll('\u065E', '\u08F1').replaceAll('\u0656', '\u08F2');

String arabicDigits(int n) => n.toString().split('').map((d) => String.fromCharCode(0x660 + int.parse(d))).join();

String _plain(String s) => s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08F0-\u08F2]'), '').replaceAll('\u0671', '\u0627');

class Quran {
  Quran(this.surahs, this.ayahs) {
    for (final a in ayahs) {
      _juzStart.putIfAbsent(a.juz, () => a.index);
      _pageStart.putIfAbsent(a.page, () => a.index);
      _juzLength[a.juz] = (_juzLength[a.juz] ?? 0) + a.arabic.length;
    }
  }

  factory Quran.parse(String json) {
    final d = jsonDecode(json) as Map<String, dynamic>;
    final surahs = [for (final s in d['surahs'] as List) Surah(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7])];
    final list = d['ayahs'] as List;
    final ayahs = [for (var i = 0; i < list.length; i++) Ayah(i, list[i][0], list[i][1], list[i][2], list[i][3], list[i][4], list[i][5], list[i][6], list[i][7])];
    return Quran(surahs, ayahs);
  }

  final List<Surah> surahs;
  final List<Ayah> ayahs;
  final Map<int, int> _juzStart = {}, _pageStart = {}, _juzLength = {};

  Surah surahOf(Ayah a) => surahs[a.surah - 1];
  Ayah at(int surah, int number) => ayahs[surahs[surah - 1].first + number - 1];
  int juzStart(int j) => _juzStart[j]!;
  int juzEnd(int j) => j == 30 ? ayahs.length : _juzStart[j + 1]!;
  List<Ayah> page(int p) => ayahs.sublist(_pageStart[p]!, p == 604 ? ayahs.length : _pageStart[p + 1]!);
  int pageStart(int p) => _pageStart[p]!;

  /// Share of its juz that an ayah represents, so every juz weighs exactly 1.
  double weight(int i) => ayahs[i].arabic.length / _juzLength[ayahs[i].juz]!;

  String label(int i) => '${surahOf(ayahs[i]).latin} ${ayahs[i].ref}';

  List<Ayah> search(String query, String lang, {int limit = 100}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final ref = RegExp(r'^(\d{1,3})\s*[:\s]\s*(\d{1,3})$').firstMatch(q);
    if (ref != null) {
      final s = int.parse(ref[1]!), a = int.parse(ref[2]!);
      return s >= 1 && s <= 114 && a >= 1 && a <= surahs[s - 1].count ? [at(s, a)] : const [];
    }
    if (q.length < 3) return const [];
    final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(q);
    final needle = arabic ? _plain(q) : q;
    return ayahs.where((a) => arabic ? _plain(a.arabic).contains(needle) : a.translation(lang).toLowerCase().contains(needle)).take(limit).toList();
  }

  List<Surah> searchSurahs(String query) {
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), '');
    final q = norm(query);
    return q.isEmpty
        ? surahs.where((s) => query.trim().isEmpty || s.arabic.contains(query.trim())).toList()
        : surahs.where((s) => '${s.number}' == q || norm(s.latin).contains(q) || norm(s.nameId).contains(q) || norm(s.nameEn).contains(q)).toList();
  }
}
