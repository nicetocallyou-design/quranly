import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/widgets.dart';
import '../audio/audio.dart';

class ThemeChoice extends StatelessWidget {
  const ThemeChoice(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
        for (final e in {'light': context.t.themeLight, 'dark': context.t.themeDark, 'system': context.t.themeSystem}.entries)
          ChoiceChip(key: Key('theme-${e.key}'), label: Text(e.value), selected: s.get<String>('theme') == e.key, onSelected: (_) => s.set('theme', e.key)),
      ]);
}

class LanguageChoice extends StatelessWidget {
  const LanguageChoice(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
        for (final e in {'id': 'Bahasa Indonesia', 'en': 'English', 'system': context.t.themeSystem}.entries)
          ChoiceChip(key: Key('lang-${e.key}'), label: Text(e.value), selected: s.get<String>('lang') == e.key, onSelected: (_) => s.set('lang', e.key)),
      ]);
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    final store = ref.watch(storeProvider);
    Widget link(IconData i, String label, String route) => ListTile(leading: Icon(i), title: Text(label), trailing: const Icon(Icons.chevron_right), onTap: () => context.push(route));

    Future<void> time(String key, bool on) async {
      if (!on) {
        await s.set(key, null);
        return;
      }
      final v = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 20, minute: 0));
      if (v != null) {
        await Native.requestPermission('notifications');
        await s.set(key, v.hour * 60 + v.minute);
      }
    }

    final reminder = s.get<int?>('quranReminder');
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(t.profile, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      SectionTitle(t.appearance),
      ThemeChoice(s),
      SectionTitle(t.language),
      LanguageChoice(s),
      SectionTitle(t.quran),
      Card(
        child: Column(children: [
          SwitchListTile(title: Text(t.mushafMode), value: s.get<bool>('mushaf'), onChanged: (v) => s.set('mushaf', v)),
          SwitchListTile(title: Text(t.translation), value: s.get<bool>('showTr'), onChanged: (v) => s.set('showTr', v)),
          SwitchListTile(title: Text(t.transliteration), value: s.get<bool>('showTl'), onChanged: (v) => s.set('showTl', v)),
          ListTile(title: Text(t.arabicSize), subtitle: Slider(value: s.num_('arabicSize'), min: 22, max: 52, onChanged: (v) => s.set('arabicSize', v))),
          ListTile(title: Text(t.translationSize), subtitle: Slider(value: s.num_('trSize'), min: 12, max: 24, onChanged: (v) => s.set('trSize', v))),
        ]),
      ),
      SectionTitle(t.audio),
      Card(
        child: Column(children: [
          ListTile(
            title: Text(t.qari),
            subtitle: DropdownButton<String>(
              isExpanded: true,
              value: s.get<String>('qari'),
              items: [for (final r in reciters.entries) DropdownMenuItem(value: r.key, child: Text(r.value.name))],
              onChanged: (v) => s.set('qari', v),
            ),
          ),
          ListTile(
            title: Text(t.speed),
            trailing: DropdownButton<double>(value: s.num_('speed'), items: [for (final v in [.75, 1.0, 1.25, 1.5]) DropdownMenuItem(value: v, child: Text('$v×'))], onChanged: (v) => ref.read(audioProvider).setSpeed(v!)),
          ),
          SwitchListTile(title: Text(t.quality), subtitle: Text(s.get<bool>('highQuality') ? t.high : t.low), value: s.get<bool>('highQuality'), onChanged: (v) => s.set('highQuality', v)),
          link(Icons.download_for_offline_outlined, t.downloads, '/downloads'),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: Text(t.clearCache),
            onTap: () async {
              await ref.read(audioProvider).clearDownloads();
              if (context.mounted) context.toast(context.t.done);
            },
          ),
        ]),
      ),
      SectionTitle(t.prayerTimes),
      Card(child: Column(children: [link(Icons.schedule, t.prayerTimes, '/prayer'), link(Icons.notifications_active_outlined, t.adhanSettings, '/adhan'), link(Icons.nightlight_outlined, t.ramadan, '/ramadan'), link(Icons.bar_chart, t.statistics, '/stats')])),
      SectionTitle(t.notifications),
      Card(
        child: Column(children: [
          SwitchListTile(title: Text(t.quranReminder), subtitle: reminder == null ? null : Text(TimeOfDay(hour: reminder ~/ 60, minute: reminder % 60).format(context)), value: reminder != null, onChanged: (v) => time('quranReminder', v)),
          SwitchListTile(title: Text(t.sessionReminder), value: s.get<bool>('sessionReminder'), onChanged: (v) => s.set('sessionReminder', v)),
          SwitchListTile(title: Text(t.prayerNotif), value: s.get<bool>('prayerNotif'), onChanged: (v) => s.set('prayerNotif', v)),
          SwitchListTile(title: Text(t.ramadanNotif), value: s.get<bool>('imsakReminder'), onChanged: (v) => s.set('imsakReminder', v)),
        ]),
      ),
      SectionTitle(t.data),
      Card(
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: Text(t.backup),
            onTap: () async {
              final ok = await Native.saveFile('quranly-backup.json', 'application/json', await store.backup(s.export()));
              if (context.mounted && ok) context.toast(context.t.done);
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(t.restore),
            onTap: () async {
              final text = await Native.openFile();
              if (text == null) return;
              try {
                final values = await store.restore(text);
                await s.setAll(values);
                if (context.mounted) context.toast(context.t.done);
              } catch (_) {
                if (context.mounted) context.toast(context.t.badBackup);
              }
            },
          ),
          ListTile(leading: const Icon(Icons.table_view_outlined), title: Text(t.exportHistory), onTap: () => Native.saveFile('quranly-history.csv', 'text/csv', store.historyCsv())),
        ]),
      ),
      SectionTitle(t.about),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const QuranlySymbol(size: 72),
            const SizedBox(height: 8),
            const Text('QURANLY', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 4)),
            const Text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
            const SizedBox(height: 12),
            const Text('Designed & Developed by NUCK DESIGN', style: TextStyle(fontWeight: FontWeight.w600)),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (d) => AlertDialog(title: Text(d.t.sources), content: const SingleChildScrollView(child: Text(_sources)), actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(d.t.close))]),
              ),
              child: Text(t.sources),
            ),
          ]),
        ),
      ),
    ]);
  }
}

const _sources = '''
Quran text: Uthmani, The Noble Qur'an Encyclopedia (quranenc.com)
Terjemahan Indonesia: Kementerian Agama RI, via quranenc.com
English translation: Saheeh International, via tanzil.net
Transliteration: tanzil.net
Packaged by quran-json 3.1.2 (CC BY-SA 4.0)
Juz and page data: quran-meta 7.1.0 (MIT)
Recitations: Islamic Network CDN (cdn.islamic.network), free non-commercial use
Adhan: Wikimedia Commons, CC0
Fonts: Amiri Quran and Plus Jakarta Sans (SIL OFL 1.1)
Prayer calculation: adhan-java by Batoul Apps (MIT)
''';
