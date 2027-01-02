import 'dart:convert';
import 'package:flutter/services.dart';

/// Single bridge to Kotlin: prayer calculation, alarms, widgets, files and permissions.
abstract final class Native {
  static const _c = MethodChannel('com.nuckdesign.quranly/native');
  static void Function(String route)? onRoute;

  static void init() => _c.setMethodCallHandler((call) async {
        if (call.method == 'route') onRoute?.call(call.arguments as String);
      });

  static Future<T?> _call<T>(String m, [Object? args]) async {
    try {
      return await _c.invokeMethod<T>(m, args);
    } on MissingPluginException {
      return null; // unit tests run without the platform side
    }
  }

  static Future<void> configure(Map<String, Object?> cfg) => _call('configure', jsonEncode(cfg));

  /// Prayer times of one local day, or null until a location is configured.
  static Future<Map<String, DateTime>?> times(DateTime day) async {
    final r = await _call<Map<Object?, Object?>>('times', {'y': day.year, 'm': day.month, 'd': day.day});
    return r?.map((k, v) => MapEntry(k as String, DateTime.fromMillisecondsSinceEpoch(v as int)));
  }

  static Future<({int day, int month, int year})?> hijri(DateTime d) async {
    final r = await _call<Map<Object?, Object?>>('hijri', d.millisecondsSinceEpoch);
    return r == null ? null : (day: r['d'] as int, month: r['m'] as int, year: r['y'] as int);
  }

  /// A buzz that confirms a dzikir count; [done] gives a double buzz.
  static Future<void> vibrate({bool done = false}) => _call('vibrate', done);
  static Future<void> widgetData(Map<String, Object?> data) => _call('widgetData', data);
  static Future<void> testAdhan(String prayer) => _call('testAdhan', prayer);
  static Future<void> testAlarm(int seconds) => _call('testAlarm', seconds);
  static Future<void> stopAdhan() => _call('stopAdhan');
  static Future<bool> isAdhanPlaying() async => await _call<bool>('isPlaying') ?? false;
  static Future<int> scheduledCount() async => await _call<int>('scheduledCount') ?? 0;
  static Future<Map<Object?, Object?>> permissions() async => await _call<Map<Object?, Object?>>('permissions') ?? const {};
  static Future<void> requestPermission(String which) => _call('requestPermission', which);
  static Future<String?> pickSound() => _call<String>('pickSound');
  static Future<bool> saveFile(String name, String mime, String content) async => await _call<bool>('saveFile', {'name': name, 'mime': mime, 'content': content}) ?? false;
  static Future<String?> openFile() => _call<String>('openFile');
  static Future<void> share(String text) => _call('share', text);
  static Future<String?> initialRoute() => _call<String>('initialRoute');
}
