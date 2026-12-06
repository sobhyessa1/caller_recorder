import 'package:caller_recorder/domain/models/call_recording.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CallRecording', () {
    test('toMap and fromMap round-trip preserves all fields', () {
      final timestamp = DateTime(2026, 12, 6, 14, 30, 0);
      final recording = CallRecording(
        id: 42,
        contactName: 'Alice',
        contactNumber: '+15551234567',
        durationSeconds: 125,
        timestamp: timestamp,
        filePath: '/data/recordings/+15551234567_20261206_143000.m4a',
        fileSizeBytes: 204800,
      );

      final map = recording.toMap();
      final restored = CallRecording.fromMap(map);

      expect(restored.id, 42);
      expect(restored.contactName, 'Alice');
      expect(restored.contactNumber, '+15551234567');
      expect(restored.durationSeconds, 125);
      expect(restored.timestamp, timestamp);
      expect(restored.filePath, recording.filePath);
      expect(restored.fileSizeBytes, 204800);
      expect(restored.displayTitle, 'Alice');
    });

    test('displayTitle falls back to contactNumber when contactName is empty', () {
      final recording = CallRecording(
        contactName: '',
        contactNumber: '+15559876543',
        durationSeconds: 10,
        timestamp: DateTime.now(),
        filePath: '/tmp/test.m4a',
        fileSizeBytes: 1024,
      );

      expect(recording.displayTitle, '+15559876543');
    });
  });
}

