import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import 'audio.dart';

class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(audioProvider);
    final s = ref.watch(settingsProvider);
    final surah = a.surah;
    if (surah == null) return const SizedBox.shrink();
    final t = context.t;
    final q = ref.watch(quranProvider);
    ref.watch(playingAyahProvider);
    final index = a.ayahIndex ?? q.surahs[surah - 1].first;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (a.downloadingSurah != null) LinearProgressIndicator(value: a.downloadProgress),
        ListTile(
          dense: true,
          title: Text(q.label(index), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(a.error ? t.audioError : reciters[s.get<String>('qari')]!.name, maxLines: 2),
          trailing: IconButton(tooltip: t.close, icon: const Icon(Icons.close), onPressed: a.close),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          IconButton(
            tooltip: switch (a.repeat) { Repeat.off => t.repeatOff, Repeat.ayah => t.repeatAyah, Repeat.surah => t.repeatSurah },
            icon: Icon(a.repeat == Repeat.ayah ? Icons.repeat_one : Icons.repeat, color: a.repeat == Repeat.off ? Theme.of(context).disabledColor : null),
            onPressed: a.cycleRepeat,
          ),
          IconButton(tooltip: t.previous, icon: const Icon(Icons.skip_previous), onPressed: a.player.seekToPrevious),
          StreamBuilder<PlayerState>(
            stream: a.player.playerStateStream,
            builder: (context, snap) {
              final playing = snap.data?.playing ?? false;
              return IconButton.filled(
                tooltip: playing ? t.pause : t.play,
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                onPressed: a.error ? () => a.play(surah, q.ayahs[index].number) : (playing ? a.player.pause : a.player.play),
              );
            },
          ),
          IconButton(tooltip: t.next, icon: const Icon(Icons.skip_next), onPressed: a.player.seekToNext),
          PopupMenuButton<double>(
            tooltip: t.speed,
            onSelected: a.setSpeed,
            itemBuilder: (_) => [for (final v in [.75, 1.0, 1.25, 1.5]) PopupMenuItem(value: v, child: Text('$v×'))],
            child: Padding(padding: const EdgeInsets.all(12), child: Text('${s.num_('speed')}×')),
          ),
          FutureBuilder<bool>(
            future: a.isDownloaded(surah),
            builder: (context, snap) => IconButton(
              tooltip: snap.data == true ? t.downloaded : a.downloadingSurah != null ? t.downloading(((a.downloadProgress ?? 0) * 100).round()) : t.downloadSurah,
              icon: Icon(snap.data == true ? Icons.download_done : Icons.download),
              onPressed: snap.data == true || a.downloadingSurah != null
                  ? null
                  : () async {
                      final ok = await a.download(surah);
                      if (context.mounted) context.toast(ok ? context.t.downloaded : context.t.audioError);
                    },
            ),
          ),
        ]),
      ]),
    );
  }
}
