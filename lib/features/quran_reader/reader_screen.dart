import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../data/quran_repository.dart';
import '../../data/store.dart';
import '../../design_system/widgets.dart';
import '../audio/audio.dart';
import '../audio/player_bar.dart';

const basmalah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.start, this.target = false});
  final int start;
  /// Opened from today's target: the place reached is remembered separately from free reading.
  final bool target;
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late int _surah = ref.read(quranProvider).ayahs[widget.start].surah;
  late int _anchor = widget.start;
  PageController? _pages;
  final _tileKeys = <int, GlobalKey>{};
  final _scrollKey = GlobalKey();
  late final Store _store = ref.read(storeProvider);
  final _opened = DateTime.now();
  bool _full = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _remember(widget.start));
  }

  @override
  void dispose() {
    final seconds = DateTime.now().difference(_opened).inSeconds;
    if (seconds >= 30) _store.addSession(DateTime.now(), seconds);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pages?.dispose();
    super.dispose();
  }

  void _remember(int i) {
    if (!mounted) return;
    final n = ref.read(quranProvider).ayahs.length;
    final inTarget = widget.target && ref.read(planProvider).target.positions.any((p) => p % n == i);
    ref.read(settingsProvider).setAll({'lastAyah': i, if (inTarget) 'targetAyah': i});
  }

  /// Records today's portion up to [position], with a way back for a mistaken tap.
  Future<void> _finishThrough(int position) async {
    final store = ref.read(storeProvider);
    final fresh = [for (final p in ref.read(planProvider).target.positions) if (p <= position && !store.reads.containsKey(p)) p];
    if (fresh.isEmpty) return;
    await store.markRead(fresh, DateTime.now());
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(context.t.markedRead),
      action: SnackBarAction(label: context.t.undoSession, onPressed: () => store.unmarkRead(fresh)),
    ));
  }

  /// The button that closes a session, shown right after its last verse.
  Widget _sessionEnd(int position, String session, bool last) {
    final t = context.t;
    final theme = Theme.of(context);
    final store = ref.read(storeProvider);
    final done = ref.read(planProvider).target.positions.where((p) => p <= position).every(store.reads.containsKey);
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(last ? t.endOfToday : t.endOfSession(session), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        if (done)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary), const SizedBox(width: 8), Text(t.markedRead)])
        else
          FilledButton.icon(onPressed: () => _finishThrough(position), icon: const Icon(Icons.done_all_rounded), label: Text(t.doneHere)),
      ]),
    );
  }

  void _jump(int i) {
    final a = ref.read(quranProvider).ayahs[i];
    setState(() {
      _surah = a.surah;
      _anchor = i;
    });
    if (_pages?.hasClients ?? false) _pages!.jumpToPage(a.page - 1);
    _remember(i);
  }

  Future<void> _markThrough(Iterable<int> indexes) async {
    final q = ref.read(quranProvider);
    final khatam = ref.read(settingsProvider).get<int>('khatam');
    // Record into the first cycle that does not have each verse yet.
    final positions = <int>[
      for (final i in indexes)
        [for (var c = 0; c < khatam; c++) c * q.ayahs.length + i].firstWhere((p) => !_store.reads.containsKey(p), orElse: () => i),
    ];
    await _store.markRead(positions, DateTime.now());
    if (mounted) context.toast(context.t.markedRead);
  }

  void _actions(Ayah a) {
    final t = context.t;
    final q = ref.read(quranProvider);
    final text = '${a.arabic}\n\n${a.translation(context.lang)}\n(QS ${q.surahOf(a).latin} ${a.ref})';
    final today = ref.read(planProvider).target.positions.where((p) => p % q.ayahs.length <= a.index).map((p) => p % q.ayahs.length).toList();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        Widget item(IconData icon, String label, VoidCallback run) => ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.pop(sheet);
                run();
              },
            );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(title: Text(q.label(a.index), style: const TextStyle(fontWeight: FontWeight.w700))),
              item(Icons.play_arrow, t.play, () => ref.read(audioProvider).play(a.surah, a.number)),
              item(Icons.done_all, t.markReadHere, () {
                // Today's portion up to this verse; outside the portion, only the surah up to it.
                final inToday = today.contains(a.index);
                _markThrough(inToday ? today : [for (var i = q.surahOf(a).first; i <= a.index; i++) i]);
              }),
              item(_store.bookmarks.contains(a.index) ? Icons.bookmark_remove : Icons.bookmark_add_outlined, _store.bookmarks.contains(a.index) ? t.removeBookmark : t.bookmark, () => _store.toggleBookmark(a.index)),
              item(Icons.copy, t.copy, () {
                Clipboard.setData(ClipboardData(text: text));
                context.toast(t.copied);
              }),
              item(Icons.share, t.share, () => Native.share(text)),
            ]),
          ),
        );
      },
    );
  }

  void _displaySheet() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheet) => Consumer(builder: (context, ref, _) {
          final s = ref.watch(settingsProvider);
          final t = context.t;
          Widget slider(String label, String key, double min, double max) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                child: Row(children: [
                  SizedBox(width: 120, child: Text(label)),
                  Expanded(child: Slider(value: s.num_(key).clamp(min, max), min: min, max: max, label: s.num_(key).toStringAsFixed(1), onChanged: (v) => s.set(key, v))),
                ]),
              );
          Widget toggle(String label, String key) => SwitchListTile(title: Text(label), value: s.get<bool>(key), onChanged: (v) => s.set(key, v));
          return SafeArea(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(t.readingView, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [ButtonSegment(value: false, label: Text(t.verseView)), ButtonSegment(value: true, label: Text(t.mushafMode))],
                  selected: {s.get<bool>('mushaf')},
                  onSelectionChanged: (v) => s.set('mushaf', v.first),
                ),
                toggle(t.translation, 'showTr'),
                toggle(t.transliteration, 'showTl'),
                slider(t.arabicSize, 'arabicSize', 22, 52),
                slider(t.translationSize, 'trSize', 12, 24),
                slider(t.lineSpacing, 'lineHeight', 1.8, 3),
                ListTile(
                  leading: const Icon(Icons.fullscreen_rounded),
                  title: Text(t.fullScreen),
                  onTap: () {
                    Navigator.pop(sheet);
                    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
                    setState(() => _full = true);
                  },
                ),
              ]),
            ),
          );
        }),
      );

  Future<void> _goTo() async {
    final q = ref.read(quranProvider);
    final c = TextEditingController(text: q.ayahs[_anchor].ref);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(d.t.goTo),
        content: TextField(controller: c, autofocus: true, keyboardType: TextInputType.text, decoration: const InputDecoration(hintText: '2:255'), onSubmitted: (v) => Navigator.pop(d, v)),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(d.t.cancel)), FilledButton(onPressed: () => Navigator.pop(d, c.text), child: Text(d.t.goTo))],
      ),
    );
    if (v == null || !mounted) return;
    final hit = RegExp(r'^\s*\d+\s*[: ]\s*\d+\s*$').hasMatch(v) ? q.search(v, context.lang) : const <Ayah>[];
    if (hit.isEmpty) {
      context.toast(context.t.noResults);
    } else {
      _jump(hit.first.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    final s = ref.watch(settingsProvider);
    final store = ref.watch(storeProvider);
    final mushaf = s.get<bool>('mushaf');
    final playing = ref.watch(playingAyahProvider).value;
    if (mushaf) {
      _pages ??= PageController(initialPage: q.ayahs[_anchor].page - 1);
    } else if (_pages != null) {
      // Leaving mushaf mode: reopen at the current place next time.
      final old = _pages!;
      _pages = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return Scaffold(
      appBar: _full
          ? null
          : AppBar(
              titleSpacing: 0,
              // The title doubles as "jump to another verse".
              title: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _goTo,
                child: Tooltip(
                  message: t.goTo,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(mushaf ? t.mushafMode : q.surahs[_surah - 1].latin, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('${t.currentJuz(q.ayahs[_anchor].juz)} · ${t.page} ${q.ayahs[_anchor].page}', style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                      const Icon(Icons.expand_more_rounded),
                    ]),
                  ),
                ),
              ),
              actions: [
                IconButton(tooltip: t.play, icon: const Icon(Icons.headphones_rounded), onPressed: () => ref.read(audioProvider).play(_surah, q.ayahs[_anchor].surah == _surah ? q.ayahs[_anchor].number : 1)),
                IconButton(tooltip: t.readerSettings, icon: const Icon(Icons.text_fields_rounded), onPressed: _displaySheet),
              ],
            ),
      floatingActionButton: _full
          ? FloatingActionButton.small(
              tooltip: t.close,
              child: const Icon(Icons.fullscreen_exit),
              onPressed: () {
                SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                setState(() => _full = false);
              })
          : null,
      bottomNavigationBar: const SafeArea(child: PlayerBar()),
      body: SafeArea(
        child: mushaf
            ? PageView.builder(
                controller: _pages!,
                reverse: true, // turn pages right to left, as in a printed mushaf
                itemCount: 604,
                onPageChanged: (p) {
                  final i = q.pageStart(p + 1);
                  setState(() {
                    _surah = q.ayahs[i].surah;
                    _anchor = i;
                  });
                  _remember(i);
                },
                itemBuilder: (_, p) => _MushafPage(ayahs: q.page(p + 1), number: p + 1, playing: playing, onTap: _actions, onDone: () => _markThrough(q.page(p + 1).map((a) => a.index))),
              )
            : _verses(q, s, store, playing),
      ),
    );
  }

  Widget _verses(Quran q, AppSettings s, Store store, int? playing) {
    final t = context.t;
    final theme = Theme.of(context);
    final surah = q.surahs[_surah - 1];
    final first = surah.first, end = first + surah.count;
    final anchor = _anchor >= first && _anchor < end ? _anchor : first;
    const center = ValueKey('center');
    // Where each of today's sessions ends, keyed by verse.
    final plan = ref.watch(planProvider);
    final names = ref.watch(sessionsProvider);
    final ends = <int, (int, String, bool)>{};
    if (plan.target.positions.isNotEmpty) {
      for (var k = 0; k < plan.sessions.length && k < names.length; k++) {
        if (plan.sessions[k].isEmpty) continue;
        final position = plan.sessions[k].positions.last;
        ends[position % q.ayahs.length] = (position, prayerName(t, names[k]), position == plan.target.positions.last);
      }
    }

    Widget tile(int i) {
      final a = q.ayahs[i];
      final read = store.reads.containsKey(i);
      return Material(
        key: _tileKeys.putIfAbsent(i, GlobalKey.new),
        color: playing == i ? theme.colorScheme.secondaryContainer : Colors.transparent,
        child: InkWell(
          onTap: () {
            _remember(i);
            _actions(a);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                NumberMark(a.number),
                const SizedBox(width: 4),
                if (store.bookmarks.contains(i)) Icon(Icons.bookmark_rounded, size: 18, color: theme.colorScheme.secondary, semanticLabel: t.bookmark),
                if (read) Icon(Icons.check_circle_rounded, size: 18, color: theme.colorScheme.primary, semanticLabel: t.completed),
                const Spacer(),
                IconButton(tooltip: t.play, icon: const Icon(Icons.play_arrow_rounded), onPressed: () => ref.read(audioProvider).play(a.surah, a.number)),
                IconButton(tooltip: t.moreActions, icon: const Icon(Icons.more_horiz_rounded), onPressed: () => _actions(a)),
              ]),
              Text('${displayArabic(a.arabic)} \u06DD${arabicDigits(a.number)}',
                  textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: TextStyle(fontFamily: 'AmiriQuran', fontSize: s.num_('arabicSize'), height: s.num_('lineHeight'))),
              if (s.get<bool>('showTl')) Padding(padding: const EdgeInsets.only(top: 8), child: Text(a.latin, style: TextStyle(fontSize: s.num_('trSize'), fontStyle: FontStyle.italic, color: theme.colorScheme.secondary))),
              if (s.get<bool>('showTr')) Padding(padding: const EdgeInsets.only(top: 8), child: Text(a.translation(context.lang), style: TextStyle(fontSize: s.num_('trSize'), height: 1.6))),
              const Divider(height: 28),
              if (ends[i] case final end?) _sessionEnd(end.$1, end.$2, end.$3),
            ]),
          ),
        ),
      );
    }

    Widget header() => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text(surah.arabic, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 34)),
            Text('${surah.latin} · ${surah.meaning(context.lang)} · ${t.verses(surah.count)}'),
            if (surah.number != 1 && surah.number != 9) Padding(padding: const EdgeInsets.only(top: 12), child: Text(displayArabic(basmalah), textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 28))),
          ]),
        );

    Widget footer() => Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            if (surah.number > 1) OutlinedButton(onPressed: () => _jump(q.surahs[surah.number - 2].first), child: Text(t.previous)),
            const Spacer(),
            if (surah.number < 114) FilledButton(onPressed: () => _jump(end), child: Text(t.next)),
          ]),
        );

    // Two slivers around a center key open directly at any verse without measuring the ones before it.
    return NotificationListener<ScrollEndNotification>(
      key: _scrollKey,
      onNotification: (_) {
        _rememberTopVerse(first, end);
        return false;
      },
      child: CustomScrollView(
        key: ValueKey('$_surah-$anchor'),
        center: center,
        slivers: [
          SliverList.builder(itemCount: anchor - first + 1, itemBuilder: (_, i) => i == anchor - first ? header() : tile(anchor - 1 - i)),
          SliverList.builder(key: center, itemCount: end - anchor + 1, itemBuilder: (_, i) => i == end - anchor ? footer() : tile(anchor + i)),
        ],
      ),
    );
  }

  /// The first verse whose lower part is still on screen is the reading position.
  void _rememberTopVerse(int first, int end) {
    final view = _scrollKey.currentContext?.findRenderObject() as RenderBox?;
    if (view == null) return;
    final top = view.localToGlobal(Offset.zero).dy;
    int? best;
    for (final e in _tileKeys.entries) {
      if (e.key < first || e.key >= end) continue;
      final box = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy + box.size.height > top + 48 && (best == null || e.key < best)) best = e.key;
    }
    if (best != null && best != ref.read(settingsProvider).get<int>('lastAyah')) _remember(best);
  }
}

class _MushafPage extends ConsumerStatefulWidget {
  const _MushafPage({required this.ayahs, required this.number, required this.playing, required this.onTap, required this.onDone});
  final List<Ayah> ayahs;
  final int number;
  final int? playing;
  final void Function(Ayah) onTap;
  final VoidCallback onDone;
  @override
  ConsumerState<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends ConsumerState<_MushafPage> {
  final _taps = <TapGestureRecognizer>[];

  void _clear() {
    for (final r in _taps) {
      r.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final q = ref.watch(quranProvider);
    final s = ref.watch(settingsProvider);
    final theme = Theme.of(context);
    final style = TextStyle(fontFamily: 'AmiriQuran', fontSize: s.num_('arabicSize') - 4, height: s.num_('lineHeight'), color: theme.colorScheme.onSurface);
    final blocks = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(Text.rich(TextSpan(children: spans), textDirection: TextDirection.rtl, textAlign: TextAlign.justify, style: style));
      spans = [];
    }

    for (final a in widget.ayahs) {
      if (a.number == 1) {
        flush();
        final surah = q.surahOf(a);
        blocks.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: theme.colorScheme.secondary))),
          child: Text(surah.arabic, textAlign: TextAlign.center, style: style),
        ));
        if (surah.number != 1 && surah.number != 9) blocks.add(Text(displayArabic(basmalah), textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: style));
      }
      final tap = TapGestureRecognizer()..onTap = () => widget.onTap(a);
      _taps.add(tap);
      spans.add(TextSpan(
        text: '${displayArabic(a.arabic)} \u06DD${arabicDigits(a.number)} ',
        recognizer: tap,
        style: widget.playing == a.index ? TextStyle(backgroundColor: theme.colorScheme.secondaryContainer) : null,
      ));
    }
    flush();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Text('${context.t.currentJuz(widget.ayahs.first.juz)} · ${context.t.page} ${widget.number}', textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.secondary)),
      ...blocks,
      const SizedBox(height: 16),
      Center(child: OutlinedButton.icon(onPressed: widget.onDone, icon: const Icon(Icons.done_all), label: Text(context.t.markPage))),
    ]);
  }
}
