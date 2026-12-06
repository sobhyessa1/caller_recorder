import 'package:caller_recorder/core/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters', () {
    test('formatDuration formats seconds, minutes, and hours', () {
      expect(Formatters.formatDuration(0), '00:00');
      expect(Formatters.formatDuration(65), '01:05');
      expect(Formatters.formatDuration(3661), '1:01:01');
    });

    test('formatFileSize formats bytes, KB, and MB', () {
      expect(Formatters.formatFileSize(512), '512 B');
      expect(Formatters.formatFileSize(2048), '2.0 KB');
      expect(Formatters.formatFileSize(5 * 1024 * 1024), '5.0 MB');
    });

    test('sanitizeForFilename strips unsafe characters', () {
      expect(Formatters.sanitizeForFilename('+1 (555) 123-4567'), '+15551234567');
      expect(Formatters.sanitizeForFilename(''), 'unknown');
      expect(Formatters.sanitizeForFilename('---'), 'unknown');
    });
  });
}

