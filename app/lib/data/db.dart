import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The phone's local database: the main copy of all data, so the app works
/// with no signal.
///
/// Records are stored as JSON with a kind, an id and a version, which keeps
/// them easy to bundle into QR codes and merge later. Every write also goes to
/// the `changes` table: the audit trail.
class Db {
  Db._(this._db);
  final Database _db;

  static Future<Db> open() async {
    final path = p.join(await getDatabasesPath(), 'sanad.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
        CREATE TABLE records (
          kind TEXT NOT NULL,
          id TEXT NOT NULL,
          version INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          data TEXT NOT NULL,
          PRIMARY KEY (kind, id)
        )''');
        await db.execute('''
        CREATE TABLE changes (
          seq INTEGER PRIMARY KEY AUTOINCREMENT,
          kind TEXT NOT NULL,
          record_id TEXT NOT NULL,
          version INTEGER NOT NULL,
          actor_id TEXT NOT NULL,
          at INTEGER NOT NULL,
          diff TEXT NOT NULL
        )''');
        await db.execute('CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      },
    );
    return Db._(db);
  }

  Future<List<Map<String, Object?>>> all(String kind) async {
    final rows = await _db.query('records', columns: ['data'], where: 'kind = ?', whereArgs: [kind]);
    return [for (final r in rows) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()];
  }

  /// Saves a record and logs the change.
  Future<void> put(
    String kind,
    String id,
    Map<String, Object?> data, {
    required int version,
    required DateTime updatedAt,
    required String actorId,
    Map<String, Object?> diff = const {},
  }) async {
    await _db.transaction((tx) async {
      await tx.insert('records', {
        'kind': kind,
        'id': id,
        'version': version,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'data': jsonEncode(data),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await tx.insert('changes', {
        'kind': kind,
        'record_id': id,
        'version': version,
        'actor_id': actorId,
        'at': updatedAt.millisecondsSinceEpoch,
        'diff': jsonEncode(diff.isEmpty ? data : diff),
      });
    });
  }

  /// Saves many records at once without logging (used to load demo data).
  Future<void> putMany(String kind, Iterable<(String, int, DateTime, Map<String, Object?>)> rows) async {
    final batch = _db.batch();
    for (final (id, version, updatedAt, data) in rows) {
      batch.insert('records', {
        'kind': kind,
        'id': id,
        'version': version,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'data': jsonEncode(data),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<String?> getKv(String key) async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setKv(String key, String value) => _db.insert('kv', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<int> changeCount() async => Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM changes')) ?? 0;

  /// Deletes every record and the change log. Keeps the profile.
  Future<void> clearRecords() async {
    await _db.delete('records');
    await _db.delete('changes');
  }

  Future<void> deleteMany(String kind, Iterable<String> ids) async {
    final batch = _db.batch();
    for (final id in ids) {
      batch.delete('records', where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
    }
    await batch.commit(noResult: true);
  }
}
