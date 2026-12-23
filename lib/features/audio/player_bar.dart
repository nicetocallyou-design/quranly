import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import 'audio.dart';

/// One line while listening; tap it for the full controls.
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
          onTap: () => showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (_) => const _Controls()),
          leading: _PlayButton(a),
          title: Text(q.label(index), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(a.error ? t.audioError : reciters[s.get<String>('qari')]!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(tooltip: t.next, icon: const Icon(Icons.skip_next_rounded), onPressed: a.player.seekToNext),
            IconButton(tooltip: t.close, icon: const Icon(Icons.close_rounded), onPressed: a.close),
          ]),
        ),
      ]),
    );
  }
}

class _PlayButton extends ConsumerWidget {
  const _PlayButton(this.a, {this.size = 24});
  final AudioController a;
  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final q = ref.watch(quranProvider);
    return StreamBuilder<PlayerState>(
      stream: a.player.playerStateStream,
      builder: (context, snap) {
        final playing = snap.data?.playing ?? false;
        return IconButton.filled(
          iconSize: size,
          tooltip: playing ? t.pause : t.play,
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          onPressed: a.error ? () => a.play(a.surah!, q.ayahs[a.ayahIndex ?? q.surahs[a.surah! - 1].first].number) : (playing ? a.player.pause : a.player.play),
        );
      },
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(audioProvider);
    final s = ref.watch(settingsProvider);
    final surah = a.surah;
    if (surah == null) return const SizedBox(height: 80);
    final t = context.t;
    final q = ref.watch(quranProvider);
    ref.watch(playingAyahProvider);
    final theme = Theme.of(context);
    final repeat = switch (a.repeat) { Repeat.off => t.repeatOff, Repeat.ayah => t.repeatAyah, Repeat.surah => t.repeatSurah };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(q.label(a.ayahIndex ?? q.surahs[surah - 1].first), style: theme.textTheme.titleLarge),
          Text(a.error ? t.audioError : reciters[s.get<String>('qari')]!.name, style: theme.textTheme.bodySmall),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(iconSize: 36, tooltip: t.previous, icon: const Icon(Icons.skip_previous_rounded), onPressed: a.player.seekToPrevious),
            const SizedBox(width: 20),
            _PlayButton(a, size: 40),
            const SizedBox(width: 20),
            IconButton(iconSize: 36, tooltip: t.next, icon: const Icon(Icons.skip_next_rounded), onPressed: a.player.seekToNext),
          ]),
          const SizedBox(height: 20),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            ActionChip(avatar: Icon(a.repeat == Repeat.ayah ? Icons.repeat_one_rounded : Icons.repeat_rounded), label: Text(repeat), onPressed: a.cycleRepeat),
            PopupMenuButton<double>(
              tooltip: t.speed,
              onSelected: a.setSpeed,
              itemBuilder: (_) => [for (final v in [.75, 1.0, 1.25, 1.5]) PopupMenuItem(value: v, child: Text('$v×'))],
              child: Chip(avatar: const Icon(Icons.speed_rounded), label: Text('${s.num_('speed')}×')),
            ),
            FutureBuilder<bool>(
              future: a.isDownloaded(surah),
              builder: (context, snap) => ActionChip(
                avatar: Icon(snap.data == true ? Icons.download_done_rounded : Icons.download_rounded),
                label: Text(snap.data == true ? t.downloaded : a.downloadingSurah != null ? t.downloading(((a.downloadProgress ?? 0) * 100).round()) : t.downloadSurah),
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
      ),
    );
  }
}
