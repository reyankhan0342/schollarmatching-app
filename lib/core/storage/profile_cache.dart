import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// User-isolated SQLite profile snapshot cache.
class ProfileCache {
  Database? _db;
  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await openDatabase(p.join(await getDatabasesPath(),'scholarmatch_cache.db'),version:1,
      onCreate:(db,version) async => db.execute('CREATE TABLE profile_cache (user_id TEXT PRIMARY KEY, profile_json TEXT NOT NULL, updated_at TEXT NOT NULL)'));
    return _db!;
  }
  Future<Map<String,dynamic>?> read(String uid) async {
    final rows=await (await db).query('profile_cache',where:'user_id = ?',whereArgs:[uid],limit:1);
    if(rows.isEmpty) return null;
    return Map<String,dynamic>.from(jsonDecode(rows.first['profile_json']! as String) as Map);
  }
  Future<void> write(String uid,Map<String,dynamic> data) async {
    await (await db).insert('profile_cache',{'user_id':uid,'profile_json':jsonEncode(data),
      'updated_at':DateTime.now().toUtc().toIso8601String()},conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<void> delete(String uid) async {await (await db).delete('profile_cache',where:'user_id = ?',whereArgs:[uid]);}
  Future<void> close() async {await _db?.close();_db=null;}
}
