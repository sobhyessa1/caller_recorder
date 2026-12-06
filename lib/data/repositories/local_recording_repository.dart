import 'dart:io';

import '../../core/constants.dart';
import '../../domain/models/call_recording.dart';
import '../../domain/repositories/recording_repository.dart';
import '../database/database_helper.dart';

/// SQLite + local filesystem implementation of [RecordingRepository].
class LocalRecordingRepository implements RecordingRepository {
  LocalRecordingRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  @override
  Future<List<CallRecording>> getAllRecordings({String? searchQuery}) async {
    final db = await _dbHelper.database;
    final trimmed = searchQuery?.trim() ?? '';

    List<Map<String, dynamic>> rows;
    if (trimmed.isEmpty) {
      rows = await db.query(
        AppConstants.recordingsTable,
        orderBy: 'timestamp DESC',
      );
    } else {
      final pattern = '%$trimmed%';
      rows = await db.query(
        AppConstants.recordingsTable,
        where: 'contact_name LIKE ? OR contact_number LIKE ?',
        whereArgs: [pattern, pattern],
        orderBy: 'timestamp DESC',
      );
    }

    return rows.map(CallRecording.fromMap).toList();
  }

  @override
  Future<CallRecording> saveRecording(CallRecording recording) async {
    final db = await _dbHelper.database;
    final id = await db.insert(
      AppConstants.recordingsTable,
      recording.toMap(),
    );
    return recording.copyWith(id: id);
  }

  @override
  Future<void> deleteRecording(CallRecording recording) async {
    final db = await _dbHelper.database;
    if (recording.id != null) {
      await db.delete(
        AppConstants.recordingsTable,
        where: 'id = ?',
        whereArgs: [recording.id],
      );
    }
    final file = File(recording.filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<int> deleteRecordingsOlderThan(Duration age) async {
    final db = await _dbHelper.database;
    final cutoff = DateTime.now().subtract(age).millisecondsSinceEpoch;
    final oldRows = await db.query(
      AppConstants.recordingsTable,
      where: 'timestamp < ?',
      whereArgs: [cutoff],
    );

    var deletedCount = 0;
    for (final row in oldRows) {
      final recording = CallRecording.fromMap(row);
      await deleteRecording(recording);
      deletedCount++;
    }
    return deletedCount;
  }

  @override
  Future<int> getTotalStorageBytes() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(file_size_bytes), 0) AS total FROM ${AppConstants.recordingsTable}',
    );
    return (result.first['total'] as int?) ?? 0;
  }
}

