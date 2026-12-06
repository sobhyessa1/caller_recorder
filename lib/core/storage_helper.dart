import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'constants.dart';
import 'formatters.dart';

/// Manages app-private recording storage and free-space checks.
class StorageHelper {
  StorageHelper._();

  static const MethodChannel _channel = MethodChannel(AppConstants.audioChannel);

  /// Returns the app-private directory where recordings are stored.
  static Future<Directory> getRecordingsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final recDir = Directory(p.join(appDir.path, AppConstants.recordingsFolderName));
    if (!await recDir.exists()) {
      await recDir.create(recursive: true);
    }
    return recDir;
  }

  /// Generates `{contact_number}_{yyyyMMdd_HHmmss}.m4a` in app-private storage.
  static Future<String> buildRecordingFilePath(
    String contactNumber,
    DateTime timestamp,
  ) async {
    final dir = await getRecordingsDirectory();
    final safeNumber = Formatters.sanitizeForFilename(contactNumber);
    final ts = Formatters.formatFileTimestamp(timestamp);
    return p.join(dir.path, '${safeNumber}_$ts.m4a');
  }

  /// Returns available internal storage in bytes, or null if unavailable.
  static Future<int?> getAvailableStorageBytes() async {
    try {
      final bytes = await _channel.invokeMethod<int>('getAvailableStorageBytes');
      return bytes;
    } on PlatformException {
      return null;
    }
  }

  /// Returns true if there is enough free space to safely start a recording.
  static Future<bool> hasEnoughStorage() async {
    final available = await getAvailableStorageBytes();
    if (available == null) return true; // Fail open if OS query fails
    return available >= AppConstants.minRequiredStorageBytes;
  }
}

