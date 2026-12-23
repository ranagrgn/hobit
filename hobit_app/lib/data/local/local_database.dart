import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/completion.dart';
import '../../models/habit.dart';

/// On-device SQLite storage. The app reads everything from here, so the daily
/// checklist works without an internet connection.
class LocalDatabase {
  Database? _db;

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('LocalDatabase.open() must be called first');
    }
    return db;
  }

  Future<void> open() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'hobit.db'),
      version: 3,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE habits ADD COLUMN priority INTEGER NOT NULL DEFAULT 1');
          await db.execute('ALTER TABLE habits ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
          await db.execute('ALTER TABLE habits ADD COLUMN buddy_id TEXT');
        }
        if (oldVersion < 3) await _addRepeatColumns(db);
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id TEXT PRIMARY KEY,
            owner_id TEXT NOT NULL,
            title TEXT NOT NULL,
            category TEXT,
            target_value INTEGER NOT NULL DEFAULT 1,
            repeat_days TEXT NOT NULL,
            repeat_type TEXT NOT NULL DEFAULT 'weekly',
            month_day INTEGER NOT NULL DEFAULT 1,
            reminder_time TEXT,
            reminder_enabled INTEGER NOT NULL DEFAULT 0,
            start_date TEXT NOT NULL,
            updated_at INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            pending_sync INTEGER NOT NULL DEFAULT 1,
            priority INTEGER NOT NULL DEFAULT 1,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            buddy_id TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE completions (
            id TEXT PRIMARY KEY,
            habit_id TEXT NOT NULL,
            owner_id TEXT NOT NULL,
            local_date TEXT NOT NULL,
            achieved_value INTEGER NOT NULL DEFAULT 1,
            completed_at INTEGER NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL,
            pending_sync INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            owner_id TEXT NOT NULL,
            key TEXT NOT NULL,
            value TEXT,
            PRIMARY KEY (owner_id, key)
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_habits_owner ON habits(owner_id)');
        await db.execute(
            'CREATE INDEX idx_completions_owner ON completions(owner_id, local_date)');
      },
    );
  }

  /// Existing habits become 'weekly', which is what they were. The columns may
  /// already exist: installing an older build and then this one again lowers
  /// the version number but keeps the table.
  static Future<void> _addRepeatColumns(Database db) async {
    final columns = (await db.rawQuery('PRAGMA table_info(habits)')).map((c) => c['name']).toSet();
    if (!columns.contains('repeat_type')) {
      await db.execute("ALTER TABLE habits ADD COLUMN repeat_type TEXT NOT NULL DEFAULT 'weekly'");
    }
    if (!columns.contains('month_day')) {
      await db.execute('ALTER TABLE habits ADD COLUMN month_day INTEGER NOT NULL DEFAULT 1');
    }
  }

  // ---------- Habits ----------

  Future<List<Habit>> habits(String ownerId) async {
    final rows = await _database.query(
      'habits',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'title COLLATE NOCASE',
    );
    return rows.map(Habit.fromDb).toList();
  }

  Future<void> upsertHabit(Habit habit) => _database.insert(
        'habits',
        habit.toDb(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> setHabitSynced(String id, int updatedAt) => _database.update(
        'habits',
        {'pending_sync': 0},
        where: 'id = ? AND updated_at = ?',
        whereArgs: [id, updatedAt],
      );

  // ---------- Completions ----------

  Future<List<Completion>> completions(String ownerId) async {
    final rows = await _database.query(
      'completions',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    return rows.map(Completion.fromDb).toList();
  }

  Future<void> upsertCompletion(Completion c) => _database.insert(
        'completions',
        c.toDb(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> setCompletionSynced(String id, int updatedAt) => _database.update(
        'completions',
        {'pending_sync': 0},
        where: 'id = ? AND updated_at = ?',
        whereArgs: [id, updatedAt],
      );

  /// Removes every trace of [ownerId] from this phone.
  Future<void> deleteAllFor(String ownerId) => _database.transaction((tx) async {
        for (final table in ['habits', 'completions', 'settings']) {
          await tx.delete(table, where: 'owner_id = ?', whereArgs: [ownerId]);
        }
      });

  // ---------- Settings (key/value per user) ----------

  Future<String?> getSetting(String ownerId, String key) async {
    final rows = await _database.query(
      'settings',
      where: 'owner_id = ? AND key = ?',
      whereArgs: [ownerId, key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String ownerId, String key, String? value) =>
      _database.insert(
        'settings',
        {'owner_id': ownerId, 'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}
