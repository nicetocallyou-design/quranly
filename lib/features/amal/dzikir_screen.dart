import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/common.dart';
import '../../core/native.dart';
import '../../data/store.dart';

/// One reading of the morning or evening dzikir, exactly as in assets/dzikir (github.com/fitrahive/dua-dhikr).
typedef Dzikir = ({String title, String arabic, String latin, String translation, String notes, String virtue, String source});

List<Dzikir> parseDzikir(String json) {
  final data = jsonDecode(json);
  return [
    for (final m in (data is List ? data : (data as Map)['data'] as List).cast<Map<String, dynamic>>())
      (
        title: m['title'] as String,
        arabic: m['arabic'] as String,
        latin: m['latin'] as String,
        translation: m['translation'] as String,
        notes: m['notes'] as String,
        virtue: m['fawaid'] as String? ?? '',
        source: m['source'] as String,
      ),
  ];
}

/// How many times to read it: the first number in "Dibaca 3x".
int timesOf(Dzikir d) => int.tryParse(RegExp(r'\d+').firstMatch(d.notes)?.group(0) ?? '') ?? 1;

final dzikirProvider = FutureProvider.family<List<Dzikir>, String>((ref, name) async => parseDzikir(await rootBundle.loadString('assets/dzikir/$name.json')));

class DzikirList extends ConsumerStatefulWidget {
  const DzikirList({super.key, required this.evening});
  final bool evening;
  @override
  ConsumerState<DzikirList> createState() => _DzikirListState();
}

class _DzikirListState extends ConsumerState<DzikirList> {
  final _counts = <int, int>{};
  // Counts are kept per day, so tomorrow starts from zero.
  late final String _key = 'dzikir:${DateTime.now().toIso8601String().substring(0, 10)}:${widget.evening ? 'pm' : 'am'}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = ref.read(storeProvider);
    for (var i = 0; i < 30; i++) {
      final v = await store.counter('$_key:$i');
      if (v > 0) _counts[i] = v;
    }
    if (mounted) setState(() {});
  }

  void _set(int i, int v) {
    setState(() => _counts[i] = v);
    ref.read(storeProvider).setCounter('$_key:$i', v);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final lang = context.lang == 'id' ? 'id' : 'en';
    final list = ref.watch(dzikirProvider('${widget.evening ? 'evening' : 'morning'}_$lang')).valueOrNull;
    if (list == null) return const Center(child: CircularProgressIndicator());
    final done = [for (var i = 0; i < list.length; i++) if ((_counts[i] ?? 0) >= timesOf(list[i])) i].length;
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: list.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t.dzikirDone(done, list.length), style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: done / list.length, minHeight: 8, borderRadius: BorderRadius.circular(4)),
            ]),
          );
        }
        if (index == list.length + 1) {
          return Column(children: [
            TextButton(
              onPressed: () {
                for (var i = 0; i < list.length; i++) {
                  _set(i, 0);
                }
              },
              child: Text(t.reset),
            ),
            Text(t.dzikirSource, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ]);
        }
        final i = index - 1, d = list[i], times = timesOf(d), count = _counts[i] ?? 0;
        return Card(
          key: ValueKey(i),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${i + 1}. ${d.title}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(d.notes, style: TextStyle(fontSize: 12, color: theme.colorScheme.secondary)),
              const SizedBox(height: 12),
              Text(d.arabic, textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 26, height: 2.2)),
              const SizedBox(height: 8),
              Text(d.latin, style: TextStyle(fontStyle: FontStyle.italic, color: theme.colorScheme.secondary)),
              const SizedBox(height: 8),
              Text(d.translation),
              ExpansionTile(
                title: Text(t.virtueAndSource, style: const TextStyle(fontSize: 13)),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                children: [
                  if (d.virtue.isNotEmpty) Text(d.virtue),
                  const SizedBox(height: 8),
                  Text(d.source, style: theme.textTheme.bodySmall),
                ],
              ),
              FilledButton.icon(
                onPressed: count >= times
                    ? null
                    : () {
                        Native.vibrate(done: count + 1 >= times);
                        _set(i, count + 1);
                      },
                icon: Icon(count >= times ? Icons.check_circle : Icons.touch_app_rounded),
                label: Text(count >= times ? t.dzikirFinished : '${t.tapToCount} · $count/$times'),
              ),
            ]),
          ),
        );
      },
    );
  }
}
