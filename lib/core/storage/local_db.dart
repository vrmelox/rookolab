import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class LocalDb {
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      p.join(dbPath, 'rookolab.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE notebooks (
            path TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            last_opened INTEGER,
            is_pinned INTEGER DEFAULT 0,
            kernel_name TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE recent_files (
            path TEXT PRIMARY KEY,
            opened_at INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> recordOpen(String path, String name, {String? kernelName}) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;

    await database.insert(
      'notebooks',
      {'path': path, 'name': name, 'last_opened': now, 'kernel_name': kernelName},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await database.insert(
      'recent_files',
      {'path': path, 'opened_at': now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> getRecentNotebooks({int limit = 10}) async {
    final database = await db;
    return database.rawQuery('''
      SELECT n.path, n.name, n.last_opened, n.is_pinned, n.kernel_name
      FROM notebooks n
      JOIN recent_files r ON r.path = n.path
      ORDER BY r.opened_at DESC
      LIMIT ?
    ''', [limit]);
  }

  Future<void> deleteNotebookMeta(String path) async {
    final database = await db;
    await database.delete('notebooks', where: 'path = ?', whereArgs: [path]);
    await database.delete('recent_files', where: 'path = ?', whereArgs: [path]);
  }
}
