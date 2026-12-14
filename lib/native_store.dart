import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show compute;
import 'package:sqflite/sqflite.dart';
import 'native_data.dart';
import 'studio_data.dart';

/// Keep the 17.3 table intact. The latest version is fetched without reading
/// previous revisions, even for a school with a long editing history.
class NativeStore {
  NativeStore(this.db, this.school);
  final Database db;
  final String school;
  static const _chunk = 256 * 1024;
  Future<void> _tail = Future.value();
  Future<void> get idle => _tail;

  Future<void> open() async {
    await db.execute('CREATE TABLE IF NOT EXISTS native_studio ('
        'school TEXT NOT NULL, revision INTEGER NOT NULL, part INTEGER NOT NULL, data BLOB NOT NULL, '
        'PRIMARY KEY(school,revision,part))');
  }

  Future<List<int>> revisions() async {
    await idle;
    final rows = await db.query('native_studio',
        columns: ['revision'],
        where: 'school=? AND part=0',
        whereArgs: [school],
        orderBy: 'revision DESC');
    return [for (final row in rows) row['revision'] as int];
  }

  static RecordData _decode(Uint8List bytes) =>
      jsonDecode(utf8.decode(gzip.decode(bytes))) as RecordData;
  static RecordData _convert(Uint8List bytes) =>
      nativeDraft(_decode(bytes)['s'] as RecordData);
  static Uint8List _encode(RecordData value) =>
      Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(value))));
  static Uint8List _join(List<Map<String, Object?>> rows) {
    final buffer = BytesBuilder(copy: false);
    for (final row in rows) {
      buffer.add(row['data'] as Uint8List);
    }
    return buffer.takeBytes();
  }

  Future<RecordData?> read([int? revision]) async {
    final rev = revision ?? (await revisions()).firstOrNull;
    if (rev == null) return null;
    final rows = await db.query('native_studio',
        columns: ['data'],
        where: 'school=? AND revision=?',
        whereArgs: [school, rev],
        orderBy: 'part');
    if (rows.isEmpty) return null;
    return compute(_decode, _join(rows));
  }

  Future<RecordData?> migrateCompact() async {
    if ((await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='compact_studio'"))
        .isEmpty) return null;
    final rows = await db.query('compact_studio',
        columns: ['data'],
        where: 'school=?',
        whereArgs: [school],
        orderBy: 'part');
    if (rows.isEmpty) return null;
    final draft = await compute(_convert, _join(rows));
    await write(draft);
    return draft;
  }

  // Delete only the selected list, including copies in local undo history.
  // Keep independent rosters, other lists, other schools and external backups.
  static Uint8List? _withoutList((Uint8List, String) input) {
    final state = _decode(input.$1);
    final id = input.$2;
    var changed = false;
    for (final key in ['lists', 'inactive', 'trash']) {
      final items = state[key] as List?;
      if (items == null) continue;
      final before = items.length;
      items.removeWhere((e) => (key == 'trash' ? e['list'] : e)?['id'] == id);
      changed = changed || before != items.length;
    }
    if (!changed) return null;
    final active = state['lists'] as List;
    if (active.isEmpty) return Uint8List(0);
    if (state['selected'] == id) {
      state['selected'] = active.first['id'];
      state['grade'] = active.first['grade'];
    }
    (state['rememberedLists'] as Map?)?.removeWhere((_, v) => v == id);
    return _encode(state);
  }

  void _append(Batch batch, int revision, Uint8List data) {
    for (int i = 0; i < data.length; i += _chunk) {
      batch.insert('native_studio', {
        'school': school,
        'revision': revision,
        'part': i ~/ _chunk,
        'data':
            Uint8List.sublistView(data, i, math.min(i + _chunk, data.length))
      });
    }
  }

  Future<void> _purge(Transaction txn, String id) async {
    final versions = await txn.query('native_studio',
        columns: ['revision'],
        where: 'school=? AND part=0',
        whereArgs: [school]);
    for (final version in versions) {
      final rev = version['revision'] as int;
      final rows = await txn.query('native_studio',
          columns: ['data'],
          where: 'school=? AND revision=?',
          whereArgs: [school, rev],
          orderBy: 'part');
      final updated = await compute(_withoutList, (_join(rows), id));
      if (updated == null) continue;
      final batch = txn.batch();
      batch.delete('native_studio',
          where: 'school=? AND revision=?', whereArgs: [school, rev]);
      _append(batch, rev, updated);
      await batch.commit(noResult: true);
    }
  }

  Future<void> write(RecordData value, {String? purgeId}) {
    // Start isolate copying before returning control to the next editor action.
    final encoded = compute(_encode, value);
    final previous = _tail;
    final result = () async {
      final data = await encoded;
      await previous;
      await db.transaction((txn) async {
        final latest = Sqflite.firstIntValue(await txn.rawQuery(
                'SELECT MAX(revision) FROM native_studio WHERE school=?',
                [school])) ??
            0;
        final revision =
            math.max(DateTime.now().millisecondsSinceEpoch, latest + 1);
        if (purgeId != null) await _purge(txn, purgeId);
        final batch = txn.batch();
        _append(batch, revision, data);
        batch.rawDelete(
            'DELETE FROM native_studio WHERE school=? AND revision NOT IN (SELECT revision FROM native_studio WHERE school=? AND part=0 ORDER BY revision DESC LIMIT 25)',
            [school, school]);
        await batch.commit(noResult: true);
      });
    }();
    _tail = result.catchError((Object _) {});
    return result;
  }
}

RecordData decodeBackup(Uint8List bytes) {
  final json = jsonDecode(utf8.decode(bytes)) as RecordData;
  if (json['version'] == 18) return nativeDraft(json);
  final db = json['database'] as Map? ?? json;
  final school = db['workspace']?['activeSchool'] ?? 'default';
  final draft = (json['nativeDraft'] ??
      db['approved-studio/$school'] ??
      json['approvedStudio']) as RecordData;
  final lists = (draft['lists'] as List).cast<RecordData>();
  final seen = <String>{};
  if (lists.isEmpty) throw const FormatException('ملف فارغ');
  for (final row in lists) {
    final l = StudioList(row);
    if (l.id.isEmpty ||
        !seen.add(l.id) ||
        l.rows.isEmpty ||
        l.columns.isEmpty ||
        l.template.cols < 1) {
      throw const FormatException('قائمة غير صالحة');
    }
  }
  if (draft['pupils'] != null && (draft['pupils'] as List).length != 6)
    throw const FormatException();
  if (draft['schoolIdentity'] == null && db['workspace']?['stamp'] != null) {
    draft['schoolIdentity'] = {'stamp': db['workspace']['stamp']};
  }
  return draft;
}

Uint8List encodeBackup(RecordData value) =>
    utf8.encode(jsonEncode({'version': 19, 'nativeDraft': value}));
