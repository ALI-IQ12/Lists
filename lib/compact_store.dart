import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:sqflite/sqflite.dart';

/// A history with school artwork can exceed Android's SQLite cursor window.
/// Store compressed chunks and replace them together in a single transaction.
class CompactStore {
  CompactStore(this.db, this.school);
  final Database db;
  final String school;
  static const chunkSize = 256 * 1024;

  Future<String?> read() async {
    await db.execute('CREATE TABLE IF NOT EXISTS compact_studio ('
        'school TEXT NOT NULL, part INTEGER NOT NULL, data BLOB NOT NULL, '
        'PRIMARY KEY(school,part))');
    final rows = await db.query('compact_studio', columns: ['data'],
        where:'school=?', whereArgs:[school],orderBy:'part');
    if(rows.isEmpty) return null;
    final data = BytesBuilder(copy:false);
    for(final row in rows) {
      data.add(row['data'] as Uint8List);
    }
    return compute(_decode,data.takeBytes());
  }

  static String _decode(Uint8List value) => utf8.decode(gzip.decode(value));
  static Uint8List _encode(String value) {
    final payload=jsonDecode(value);
    if(payload is! Map || payload['s']?['version']!=18 ||
        payload['s']['lists'] is! List || payload['v'] is! List) {
      throw const FormatException('ملف غير صالح');
    }
    return Uint8List.fromList(gzip.encode(utf8.encode(value)));
  }

  Future<void> write(String value) async {
    final data=await compute(_encode,value);
    await db.transaction((txn) async {
      final batch=txn.batch();
      batch.delete('compact_studio',where:'school=?',whereArgs:[school]);
      for(var i=0;i<data.length;i+=chunkSize){
        batch.insert('compact_studio',{
          'school':school,'part':i~/chunkSize,
          'data':Uint8List.sublistView(data,i,math.min(i+chunkSize,data.length))
        });
      }
      await batch.commit(noResult:true);
    });
  }
}
