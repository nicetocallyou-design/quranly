import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/prayer_times/hero_photo.dart';
import '../features/prayer_times/place_name.dart';
import 'native.dart';

const prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// All lightweight preferences. Persisted in SharedPreferences and mirrored to native code.
class AppSettings extends ChangeNotifier {
  AppSettings(this._p) {
    final raw = _p.getString('settings');
    if (raw != null) _v.addAll(jsonDecode(raw) as Map<String, dynamic>);
    // Older versions saved coordinates as the place name.
    if (hasLocation && RegExp(r'^(GPS )?-?\d+\.\d+, -?\d+\.\d+$').hasMatch(_v['place'] as String? ?? '')) {
      _v['place'] = nearestRegion(num_('lat'), num_('lng'))?.$1 ?? unnamedPlace;
    }
  }
  final SharedPreferences _p;
  final Map<String, dynamic> _v = {
    'theme': 'system', 'lang': 'id', 'onboarded': false,
    'arabicSize': 30.0, 'trSize': 15.0, 'lineHeight': 2.2, 'showTr': true, 'showTl': false, 'mushaf': false,
    'qari': 'ar.alafasy', 'highQuality': true, 'speed': 1.0,
    'lat': null, 'lng': null, 'place': null, 'method': 'KEMENAG', 'hanafi': false,
    'adjust': {'fajr': 0, 'sunrise': 0, 'dhuhr': 0, 'asr': 0, 'maghrib': 0, 'isha': 0}, 'hijriAdjust': 0,
    'adhanOn': false, 'adhanPrayers': {for (final p in prayerKeys) p: true}, 'sounds': {for (final p in prayerKeys) p: 'full'},
    'customSound': null, 'volume': 1.0, 'preMinutes': 0, 'prayerNotif': true,
    'quranReminder': null, 'sessionReminder': false, 'imsakReminder': false,
    'khatam': 1, 'days': 30, 'start': null, 'sessions': ['fajr', 'dhuhr', 'asr', 'tarawih'],
    'lastAyah': 0, 'targetAyah': -1, 'audioAyah': null,
  };

  T get<T>(String k) => _v[k] as T;
  double num_(String k) => (_v[k] as num).toDouble();
  Map<String, dynamic> map(String k) => Map<String, dynamic>.from(_v[k] as Map);
  List<String> get sessions => List<String>.from(_v['sessions'] as List);
  bool get hasLocation => _v['lat'] != null && _v['lng'] != null;
  DateTime get startDate => DateTime.tryParse(_v['start'] as String? ?? '') ?? DateUtils.dateOnly(DateTime.now());
  ThemeMode get themeMode => switch (_v['theme']) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
  Locale? get locale => _v['lang'] == 'system' ? null : Locale(_v['lang'] as String);

  Future<void> set(String k, Object? value) => setAll({k: value});

  Future<void> setAll(Map<String, Object?> values) async {
    _v.addAll(values);
    notifyListeners();
    await _p.setString('settings', jsonEncode(_v));
    if (values.keys.any(_nativeKeys.contains)) {
      await syncNative();
      nativeRevision++;
      notifyListeners();
    }
  }

  /// Bumped each time native code has received a changed configuration.
  int nativeRevision = 0;

  static const _nativeKeys = {'lang', 'lat', 'lng', 'place', 'method', 'hanafi', 'adjust', 'hijriAdjust', 'adhanOn', 'adhanPrayers', 'sounds', 'customSound', 'volume', 'preMinutes', 'prayerNotif', 'quranReminder', 'sessionReminder', 'imsakReminder', 'sessions'};

  /// Hands the scheduler its whole configuration; native code reschedules all alarms from it.
  Future<void> syncNative() {
    final lang = _v['lang'] == 'system' ? WidgetsBinding.instance.platformDispatcher.locale.languageCode : _v['lang'];
    return Native.configure({for (final k in _nativeKeys) k: _v[k], 'lang': lang});
  }

  Map<String, dynamic> export() => Map.of(_v);
}

final settingsProvider = ChangeNotifierProvider<AppSettings>((ref) => throw UnimplementedError('overridden in main'));
