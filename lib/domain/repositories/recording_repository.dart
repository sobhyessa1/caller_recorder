import '../models/call_recording.dart';

/// Abstract contract for managing call recording metadata and files.
abstract class RecordingRepository {
  Future<List<CallRecording>> getAllRecordings({String? searchQuery});
  Future<CallRecording> saveRecording(CallRecording recording);
  Future<void> deleteRecording(CallRecording recording);
  Future<int> deleteRecordingsOlderThan(Duration age);
  Future<int> getTotalStorageBytes();
}

