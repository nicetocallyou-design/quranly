import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/common.dart';
import '../../data/quran_repository.dart';
import '../../data/store.dart';
import '../../design_system/widgets.dart';
import '../../domain/journey.dart';
import '../audio/audio.dart';
import '../home/home_screen.dart';
import 'duas.dart';

class AmalScreen extends StatelessWidget {
  const AmalScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DefaultTabController(
      length: 5,
      child: Column(children: [
        TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [Tab(text: t.prayerTracker), Tab(text: t.dhikr), Tab(text: t.duas), Tab(text: t.charity), Tab(text: t.journal)]),
        const Expanded(child: TabBarView(children: [_Prayers(), _Dhikr(), _Duas(), _CharityTab(), _Journal()])),
      ]),
    );
  }
}

class _Prayers extends StatelessWidget {
  const _Prayers();
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [SectionTitle(context.t.prayerTracker), const PrayerChecklist()]);
}

class _Passage extends ConsumerWidget {
  const _Passage({required this.surah, required this.from, required this.to, required this.title});
  final int surah, from, to;
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quranProvider);
    final ayahs = [for (var n = from; n <= to; n++) q.at(surah, n)];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
            IconButton(tooltip: context.t.play, icon: const Icon(Icons.play_arrow), onPressed: () => ref.read(audioProvider).play(surah, from)),
          ]),
          Text(ayahs.map((a) => '${displayArabic(a.arabic)} \u06DD${arabicDigits(a.number)}').join(' '), textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 26, height: 2.2)),
          const SizedBox(height: 8),
          Text(ayahs.map((a) => a.latin).join(' '), style: TextStyle(fontStyle: FontStyle.italic, color: Theme.of(context).colorScheme.secondary)),
          const SizedBox(height: 8),
          Text(ayahs.map((a) => a.translation(context.lang)).join(' ')),
          const SizedBox(height: 4),
          Text('QS ${q.surahs[surah - 1].latin} $surah:$from${to > from ? '–$to' : ''}', style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }
}

class _Duas extends StatelessWidget {
  const _Duas();
  @override
  Widget build(BuildContext context) => ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: quranDuas.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) return SectionTitle(context.t.duasNote);
          final d = quranDuas[i - 1];
          return _Passage(surah: d.surah, from: d.from, to: d.to, title: context.lang == 'id' ? d.id : d.en);
        },
      );
}

class _Dhikr extends ConsumerStatefulWidget {
  const _Dhikr();
  @override
  ConsumerState<_Dhikr> createState() => _DhikrState();
}

class _DhikrState extends ConsumerState<_Dhikr> {
  int _phrase = 0, _count = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await ref.read(storeProvider).counter('tasbih$_phrase');
    if (mounted) setState(() => _count = v);
  }

  void _set(int v) {
    setState(() => _count = v);
    ref.read(storeProvider).setCounter('tasbih$_phrase', v);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    final p = tasbihPhrases[_phrase];
    return ListView(padding: const EdgeInsets.all(20), children: [
      SectionTitle(t.tasbih, trailing: TextButton(onPressed: () => _set(0), child: Text(t.reset))),
      Wrap(spacing: 8, children: [
        for (var i = 0; i < tasbihPhrases.length; i++)
          ChoiceChip(
              label: Text(tasbihPhrases[i].latin),
              selected: _phrase == i,
              onSelected: (_) {
                _phrase = i;
                _load();
              }),
      ]),
      const SizedBox(height: 16),
      Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            _set(_count + 1);
          },
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(children: [
              Text(p.arabic, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 32)),
              Text('$_count', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontWeight: FontWeight.w800)),
              Text(t.tapToCount),
            ]),
          ),
        ),
      ),
      for (final title in [t.morningDhikr, t.eveningDhikr])
        ExpansionTile(title: Text(title), children: [
          for (final d in dhikrPassages) _Passage(surah: d.surah, from: d.from, to: d.to, title: '${q.surahs[d.surah - 1].latin} · ${d.times}×'),
        ]),
    ]);
  }
}

class _CharityTab extends ConsumerStatefulWidget {
  const _CharityTab();
  @override
  ConsumerState<_CharityTab> createState() => _CharityState();
}

class _CharityState extends ConsumerState<_CharityTab> {
  final _amount = TextEditingController(), _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final store = ref.watch(storeProvider);
    final money = NumberFormat.decimalPattern(context.lang);
    final month = dayKey(DateTime.now()).substring(0, 7);
    return FutureBuilder<List<Charity>>(
      future: store.charity(),
      builder: (context, snap) {
        final list = snap.data ?? const [];
        final total = list.where((c) => c.day.startsWith(month)).fold(0, (a, c) => a + c.amount);
        return ListView(padding: const EdgeInsets.all(20), children: [
          Text(t.monthTotal),
          Text('Rp ${money.format(total)}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(controller: _amount, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)], decoration: InputDecoration(labelText: t.amount)),
          TextField(controller: _note, decoration: InputDecoration(labelText: t.note)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(_amount.text) ?? 0;
              if (v <= 0) return;
              store.addCharity(v, _note.text.trim());
              _amount.clear();
              _note.clear();
            },
            child: Text(t.save),
          ),
          const SizedBox(height: 12),
          if (list.isEmpty) Text(t.emptyList),
          for (final c in list)
            ListTile(
              title: Text('Rp ${money.format(c.amount)}'),
              subtitle: Text('${c.day}  ${c.note}'),
              trailing: IconButton(tooltip: t.delete, icon: const Icon(Icons.delete_outline), onPressed: () => store.remove('charity', c.id)),
            ),
        ]);
      },
    );
  }
}

class _Journal extends StatelessWidget {
  const _Journal();
  @override
  Widget build(BuildContext context) => const JournalView(kinds: ['reflection', 'gratitude', 'ramadan']);
}

class JournalView extends ConsumerStatefulWidget {
  const JournalView({super.key, required this.kinds, this.embedded = false});
  final List<String> kinds;
  final bool embedded;
  @override
  ConsumerState<JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends ConsumerState<JournalView> {
  late String _kind = widget.kinds.first;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final store = ref.watch(storeProvider);
    final names = {'reflection': t.reflection, 'gratitude': t.gratitude, 'ramadan': t.ramadanReflection};
    final children = <Widget>[
      if (widget.kinds.length > 1)
        Wrap(spacing: 8, children: [for (final k in widget.kinds) ChoiceChip(label: Text(names[k]!), selected: _kind == k, onSelected: (_) => setState(() => _kind = k))]),
      TextField(controller: _text, minLines: 3, maxLines: 8, decoration: InputDecoration(labelText: names[_kind], helperText: t.privateNote)),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: () {
          if (_text.text.trim().isEmpty) return;
          store.addJournal(_kind, _text.text.trim());
          _text.clear();
        },
        child: Text(t.save),
      ),
      FutureBuilder<List<JournalEntry>>(
        future: store.journal(_kind),
        builder: (context, snap) => Column(children: [
          if (snap.data?.isEmpty ?? false) Padding(padding: const EdgeInsets.all(12), child: Text(t.emptyList)),
          for (final e in snap.data ?? const <JournalEntry>[])
            ListTile(title: Text(e.text), subtitle: Text(e.day), trailing: IconButton(tooltip: t.delete, icon: const Icon(Icons.delete_outline), onPressed: () => store.remove('journal', e.id))),
        ]),
      ),
    ];
    return widget.embedded
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)
        : ListView(padding: const EdgeInsets.all(20), children: children);
  }
}
