import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../domain/journey.dart';

class Charity {
  Charity(this.id, this.day, this.amount, this.note);
  final int id, amount;
  final String day, note;
}

class JournalEntry {
  JournalEntry(this.id, this.day, this.kind, this.text);
  final int id;
  final String day, kind, text;
}

const _tables = {
  'reads': 'pos INTEGER PRIMARY KEY, day TEXT NOT NULL',
  'bookmarks': 'ayah INTEGER PRIMARY KEY, created INTEGER NOT NULL',
  'sessions': 'id INTEGER PRIMARY KEY, day TEXT NOT NULL, seconds INTEGER NOT NULL',
  'checks': 'day TEXT NOT NULL, item TEXT NOT NULL, PRIMARY KEY(day, item)',
  'charity': 'id INTEGER PRIMARY KEY, day TEXT NOT NULL, amount INTEGER NOT NULL, note TEXT NOT NULL',
  'journal': 'id INTEGER PRIMARY KEY, day TEXT NOT NULL, kind TEXT NOT NULL, text TEXT NOT NULL',
  'counters': 'name TEXT PRIMARY KEY, value INTEGER NOT NULL',
};

/// User records in SQLite, mirrored in memory for synchronous UI reads.
class Store extends ChangeNotifier {
  Store(this._db);
  final Database _db;
  final Map<int, String> reads = {};
  final Set<int> bookmarks = {};

  static Future<Store> open([String? path]) async {
    final db = await openDatabase(path ?? p.join(await getDatabasesPath(), 'quranly.db'), version: 1, onCreate: (db, _) async {
      for (final t in _tables.entries) {
        await db.execute('CREATE TABLE ${t.key} (${t.value})');
      }
    });
    final s = Store(db);
    await s._load();
    return s;
  }

  Future<void> _load() async {
    reads
      ..clear()
      ..addEntries((await _db.query('reads')).map((r) => MapEntry(r['pos'] as int, r['day'] as String)));
    bookmarks
      ..clear()
      ..addAll((await _db.query('bookmarks', orderBy: 'created')).map((r) => r['ayah'] as int));
  }

  Future<void> markRead(Iterable<int> positions, DateTime day) async {
    final key = dayKey(day);
    final batch = _db.batch();
    for (final pos in positions) {
      if (reads.containsKey(pos)) continue;
      reads[pos] = key;
      batch.insert('reads', {'pos': pos, 'day': key});
    }
    notifyListeners();
    await batch.commit(noResult: true);
  }

  Future<void> unmarkRead(Iterable<int> positions) async {
    final batch = _db.batch();
    for (final pos in positions) {
      reads.remove(pos);
      batch.delete('reads', where: 'pos = ?', whereArgs: [pos]);
    }
    notifyListeners();
    await batch.commit(noResult: true);
  }

  Future<void> clearReads() async {
    reads.clear();
    notifyListeners();
    await _db.delete('reads');
  }

  Future<void> toggleBookmark(int ayah) async {
    if (bookmarks.remove(ayah)) {
      await _db.delete('bookmarks', where: 'ayah = ?', whereArgs: [ayah]);
    } else {
      bookmarks.add(ayah);
      await _db.insert('bookmarks', {'ayah': ayah, 'created': DateTime.now().millisecondsSinceEpoch});
    }
    notifyListeners();
  }

  Future<void> addSession(DateTime day, int seconds) async {
    await _db.insert('sessions', {'day': dayKey(day), 'seconds': seconds});
    notifyListeners();
  }

  Future<int> sessionCount() async => Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM sessions')) ?? 0;

  Future<Set<String>> checks(DateTime day) async => (await _db.query('checks', where: 'day = ?', whereArgs: [dayKey(day)])).map((r) => r['item'] as String).toSet();

  Future<void> setCheck(DateTime day, String item, bool on) async {
    if (on) {
      await _db.insert('checks', {'day': dayKey(day), 'item': item}, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await _db.delete('checks', where: 'day = ? AND item = ?', whereArgs: [dayKey(day), item]);
    }
    notifyListeners();
  }

  Future<List<Charity>> charity() async => (await _db.query('charity', orderBy: 'id DESC')).map((r) => Charity(r['id'] as int, r['day'] as String, r['amount'] as int, r['note'] as String)).toList();

  Future<void> addCharity(int amount, String note) async {
    await _db.insert('charity', {'day': dayKey(DateTime.now()), 'amount': amount, 'note': note});
    notifyListeners();
  }

  Future<List<JournalEntry>> journal(String kind) async => (await _db.query('journal', where: 'kind = ?', whereArgs: [kind], orderBy: 'id DESC')).map((r) => JournalEntry(r['id'] as int, r['day'] as String, r['kind'] as String, r['text'] as String)).toList();

  Future<void> addJournal(String kind, String text) async {
    await _db.insert('journal', {'day': dayKey(DateTime.now()), 'kind': kind, 'text': text});
    notifyListeners();
  }

  Future<void> remove(String table, int id) async {
    await _db.delete(table, where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<int> counter(String name) async => Sqflite.firstIntValue(await _db.query('counters', columns: ['value'], where: 'name = ?', whereArgs: [name])) ?? 0;

  Future<void> setCounter(String name, int value) => _db.insert('counters', {'name': name, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String> backup(Map<String, dynamic> settings) async => jsonEncode({
        'app': 'QURANLY',
        'version': 1,
        'settings': settings,
        'tables': {for (final t in _tables.keys) t: await _db.query(t)},
      });

  /// Validates then replaces everything in one transaction. Returns the settings to apply.
  Future<Map<String, Object?>> restore(String json) async {
    final d = jsonDecode(json);
    if (d is! Map || d['app'] != 'QURANLY' || d['version'] != 1 || d['tables'] is! Map) throw const FormatException('not a backup');
    await _db.transaction((tx) async {
      for (final t in _tables.keys) {
        await tx.delete(t);
        for (final row in (d['tables'][t] as List? ?? const [])) {
          await tx.insert(t, Map<String, Object?>.from(row as Map));
        }
      }
    });
    await _load();
    notifyListeners();
    return Map<String, Object?>.from(d['settings'] as Map);
  }

  String historyCsv() {
    final count = <String, int>{};
    for (final d in reads.values) {
      count[d] = (count[d] ?? 0) + 1;
    }
    return ['date,verses_read', for (final d in count.keys.toList()..sort()) '$d,${count[d]}'].join('\n');
  }
}

final storeProvider = ChangeNotifierProvider<Store>((ref) => throw UnimplementedError('overridden in main'));
