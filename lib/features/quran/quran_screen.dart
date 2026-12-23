import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../data/quran_repository.dart';
import '../../data/store.dart';
import '../../design_system/widgets.dart';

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
    final theme = Theme.of(context);
    final q = ref.watch(quranProvider);
    final last = ref.watch(settingsProvider.select((s) => s.get<int>('lastAyah')));
    final marks = ref.watch(storeProvider).bookmarks.toList().reversed.toList();
    void open(int i) => context.push('/read/$i');
    Widget ayahTile(Ayah a) => ListTile(
          title: Text(q.label(a.index), style: theme.textTheme.titleMedium),
          subtitle: Text(a.translation(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => open(a.index),
        );
    Widget surahTile(Surah s) => ListTile(
          leading: NumberMark(s.number),
          title: Text(s.latin, style: theme.textTheme.titleMedium),
          subtitle: Text('${s.meaning(context.lang)} · ${t.verses(s.count)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
          trailing: Text(s.arabic, textDirection: TextDirection.rtl, style: TextStyle(fontFamily: 'AmiriQuran', fontSize: 22, color: theme.colorScheme.primary)),
          onTap: () => open(s.first),
        );
    final head = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageTitle(t.quran),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: t.searchHint),
        ),
      ]),
    );
    if (_query.trim().isNotEmpty) {
      final surahs = q.searchSurahs(_query);
      final ayahs = q.search(_query, context.lang);
      return Column(children: [
        head,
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
        head,
        if (last > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Card(child: NavRow(icon: Icons.history_rounded, title: t.continueReading, subtitle: q.label(last), onTap: () => open(last))),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TabBar(tabs: [for (final label in [t.surah, t.juz, t.page, t.bookmarks]) Tab(height: 40, child: FittedBox(child: Text(label)))]),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: TabBarView(children: [
            ListView.separated(
              key: const PageStorageKey('surah'),
              itemCount: 114,
              separatorBuilder: (_, _) => const Divider(indent: 72, endIndent: 20),
              itemBuilder: (_, i) => surahTile(q.surahs[i]),
            ),
            ListView.separated(
              itemCount: 30,
              separatorBuilder: (_, _) => const Divider(indent: 72, endIndent: 20),
              itemBuilder: (_, i) => ListTile(leading: NumberMark(i + 1), title: Text(t.currentJuz(i + 1), style: theme.textTheme.titleMedium), subtitle: Text(q.label(q.juzStart(i + 1)), style: theme.textTheme.bodySmall), onTap: () => open(q.juzStart(i + 1))),
            ),
            GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 72, mainAxisSpacing: 8, crossAxisSpacing: 8),
              itemCount: 604,
              itemBuilder: (_, i) => OutlinedButton(style: OutlinedButton.styleFrom(padding: EdgeInsets.zero), onPressed: () => open(q.pageStart(i + 1)), child: Text('${i + 1}')),
            ),
            marks.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const IconBadge(Icons.bookmark_add_outlined, size: 56), const SizedBox(height: 12), Text(t.noBookmarks, textAlign: TextAlign.center)])))
                : ListView.builder(itemCount: marks.length, itemBuilder: (_, i) => ayahTile(q.ayahs[marks[i]])),
          ]),
        ),
      ]),
    );
  }
}
