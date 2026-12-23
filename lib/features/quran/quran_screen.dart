import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../data/quran_repository.dart';
import '../../data/store.dart';

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});
  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    final marks = ref.watch(storeProvider).bookmarks.toList().reversed.toList();
    void open(int i) => context.push('/read/$i');
    Widget ayahTile(Ayah a) => ListTile(
          title: Text(q.label(a.index)),
          subtitle: Text(a.translation(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => open(a.index),
        );
    Widget surahTile(Surah s) => ListTile(
          leading: SizedBox(width: 32, child: Center(child: Text('${s.number}', style: const TextStyle(fontWeight: FontWeight.w700)))),
          title: Text(s.latin, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${s.meaning(context.lang)} · ${s.type == 'meccan' ? t.meccan : t.medinan} · ${t.verses(s.count)}'),
          trailing: Text(s.arabic, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 22)),
          onTap: () => open(s.first),
        );
    final search = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: t.search, hintText: t.searchHint, border: const OutlineInputBorder()),
      ),
    );
    if (_query.trim().isNotEmpty) {
      final surahs = q.searchSurahs(_query);
      final ayahs = q.search(_query, context.lang);
      return Column(children: [
        search,
        Expanded(
          child: surahs.isEmpty && ayahs.isEmpty
              ? Center(child: Text(t.noResults))
              : ListView.builder(itemCount: surahs.length + ayahs.length, itemBuilder: (_, i) => i < surahs.length ? surahTile(surahs[i]) : ayahTile(ayahs[i - surahs.length])),
        ),
      ]);
    }
    return DefaultTabController(
      length: 4,
      child: Column(children: [
        search,
        TabBar(tabs: [Tab(text: t.surah), Tab(text: t.juz), Tab(text: t.page), Tab(text: t.bookmarks)]),
        Expanded(
          child: TabBarView(children: [
            ListView.builder(key: const PageStorageKey('surah'), itemCount: 114, itemBuilder: (_, i) => surahTile(q.surahs[i])),
            ListView.builder(itemCount: 30, itemBuilder: (_, i) => ListTile(title: Text(t.currentJuz(i + 1)), subtitle: Text(q.label(q.juzStart(i + 1))), onTap: () => open(q.juzStart(i + 1)))),
            GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 72, mainAxisSpacing: 8, crossAxisSpacing: 8),
              itemCount: 604,
              itemBuilder: (_, i) => OutlinedButton(style: OutlinedButton.styleFrom(padding: EdgeInsets.zero), onPressed: () => open(q.pageStart(i + 1)), child: Text('${i + 1}')),
            ),
            marks.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(t.noBookmarks, textAlign: TextAlign.center)))
                : ListView.builder(itemCount: marks.length, itemBuilder: (_, i) => ayahTile(q.ayahs[marks[i]])),
          ]),
        ),
      ]),
    );
  }
}
