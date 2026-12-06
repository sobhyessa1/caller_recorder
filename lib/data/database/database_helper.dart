import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants.dart';

/// Singleton SQLite database helper for call recording metadata.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, AppConstants.databaseName);
    return openDatabase(
      fullPath,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.recordingsTable} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        contact_name TEXT NOT NULL,
        contact_number TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_recordings_timestamp
      ON ${AppConstants.recordingsTable} (timestamp DESC)
    ''');
  }
}

