import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/native.dart';
import '../../core/settings.dart';
import '../../data/store.dart';
import '../../design_system/theme.dart';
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
    NavRow link(IconData i, String label, String route) => NavRow(icon: i, title: label, onTap: () => context.push(route));
    return ListView(padding: pagePadding, children: [
      PageTitle(t.profile),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.appearance, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ThemeChoice(s),
          const SizedBox(height: 12),
          Text(t.language, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          LanguageChoice(s),
        ]),
      ),
      Group(children: [
        link(Icons.menu_book_rounded, t.quranAudio, '/settings/quran'),
        link(Icons.schedule_rounded, t.prayerTimes, '/prayer'),
        link(Icons.notifications_active_rounded, t.adhanSettings, '/adhan'),
        link(Icons.alarm_rounded, t.reminders, '/settings/reminders'),
      ]),
      Group(children: [
        link(Icons.explore_rounded, t.qibla, '/qibla'),
        link(Icons.nightlight_round, t.ramadan, '/ramadan'),
        link(Icons.bar_chart_rounded, t.statistics, '/stats'),
        link(Icons.save_rounded, t.dataBackup, '/settings/data'),
        link(Icons.info_outline_rounded, t.about, '/settings/about'),
      ]),
    ]);
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage(this.page, {super.key});
  final String page;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final (title, children) = switch (page) {
      'reminders' => (t.reminders, _reminders(context, s)),
      'data' => (t.dataBackup, _data(context, ref, s)),
      'about' => (t.about, _about(context)),
      _ => (t.quranAudio, _quran(context, ref, s)),
    };
    return Scaffold(appBar: AppBar(title: Text(title)), body: ListView(padding: pagePadding, children: children));
  }

  List<Widget> _quran(BuildContext context, WidgetRef ref, AppSettings s) {
    final t = context.t;
    Widget slider(String label, String key, double min, double max) => ListTile(title: Text(label), subtitle: Slider(value: s.num_(key), min: min, max: max, onChanged: (v) => s.set(key, v)));
    return [
      Group(children: [
        SwitchListTile(title: Text(t.mushafMode), value: s.get<bool>('mushaf'), onChanged: (v) => s.set('mushaf', v)),
        SwitchListTile(title: Text(t.translation), value: s.get<bool>('showTr'), onChanged: (v) => s.set('showTr', v)),
        SwitchListTile(title: Text(t.transliteration), value: s.get<bool>('showTl'), onChanged: (v) => s.set('showTl', v)),
        slider(t.arabicSize, 'arabicSize', 22, 52),
        slider(t.translationSize, 'trSize', 12, 24),
      ]),
      SectionTitle(t.audio),
      Group(children: [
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
        NavRow(icon: Icons.download_for_offline_rounded, title: t.downloads, onTap: () => context.push('/downloads')),
        ListTile(
          leading: const IconBadge(Icons.delete_sweep_rounded),
          title: Text(t.clearCache),
          onTap: () async {
            await ref.read(audioProvider).clearDownloads();
            if (context.mounted) context.toast(context.t.done);
          },
        ),
      ]),
    ];
  }

  List<Widget> _reminders(BuildContext context, AppSettings s) {
    final t = context.t;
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
    return [
      Group(children: [
        SwitchListTile(title: Text(t.quranReminder), subtitle: reminder == null ? null : Text(TimeOfDay(hour: reminder ~/ 60, minute: reminder % 60).format(context)), value: reminder != null, onChanged: (v) => time('quranReminder', v)),
        SwitchListTile(title: Text(t.sessionReminder), value: s.get<bool>('sessionReminder'), onChanged: (v) => s.set('sessionReminder', v)),
        SwitchListTile(title: Text(t.prayerNotif), value: s.get<bool>('prayerNotif'), onChanged: (v) => s.set('prayerNotif', v)),
        SwitchListTile(title: Text(t.ramadanNotif), value: s.get<bool>('imsakReminder'), onChanged: (v) => s.set('imsakReminder', v)),
      ]),
    ];
  }

  List<Widget> _data(BuildContext context, WidgetRef ref, AppSettings s) {
    final t = context.t;
    final store = ref.watch(storeProvider);
    return [
      Group(children: [
        NavRow(
          icon: Icons.save_alt_rounded,
          title: t.backup,
          onTap: () async {
            final ok = await Native.saveFile('quranly-backup.json', 'application/json', await store.backup(s.export()));
            if (context.mounted && ok) context.toast(context.t.done);
          },
        ),
        NavRow(
          icon: Icons.restore_rounded,
          title: t.restore,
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
        NavRow(icon: Icons.table_view_rounded, title: t.exportHistory, onTap: () => Native.saveFile('quranly-history.csv', 'text/csv', store.historyCsv())),
      ]),
    ];
  }

  List<Widget> _about(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    return [
      Panel(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: QuranlySymbol(size: 80)),
          const SizedBox(height: 12),
          const Text('QURANLY', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 4)),
          const Text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
          const SizedBox(height: 16),
          Text('Designed & Developed by NUCK DESIGN', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        ]),
      ),
      SectionTitle(t.sources),
      Panel(child: Text(_sources, style: theme.textTheme.bodySmall)),
    ];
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
Adhan: Masjid al-Haram recordings (Sheikh Ali Ahmed Mulla and Fajr adhan), Internet Archive item MakkahAzan, marked Public Domain by its uploader
Photos (loaded online, cropped and darkened), Wikimedia Commons (creativecommons.org/licenses):
  Al Masjid an Nabawi, Aymanzaid2, CC BY-SA 4.0
  Al-Aqsa Mosque (NE exposure), Godot13, CC BY-SA 4.0
  Masjid Al-Markaz Al-Islami Makassar, Si Gam (Nabil Berri), CC BY-SA 4.0
  Masjid Istiqlal Jakarta, AR El Syarif, CC BY-SA 4.0
  Masjid Nasional Al-Akbar Surabaya-26, Indonesiagood, CC BY 4.0
  Masjid Raya Al Mashun Medan, Herusutimbul, CC BY-SA 4.0
  Meuseujid Raya Baiturrahman, Aceh, Si Gam, CC BY-SA 3.0
Morning and evening dzikir: github.com/fitrahive/dua-dhikr (MIT, (c) 2023 Fitrahive)
Fonts: Amiri Quran and Plus Jakarta Sans (SIL OFL 1.1)
Prayer calculation: adhan-java by Batoul Apps (MIT)
''';
