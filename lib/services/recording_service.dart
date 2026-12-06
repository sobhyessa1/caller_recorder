import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

import '../core/constants.dart';
import '../core/storage_helper.dart';
import '../domain/models/call_recording.dart';

/// Handles audio recording (AAC/M4A, 44.1kHz, mono) and playing the
/// pre-recorded consent notice at the start of a call.
class RecordingService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _noticePlayer = AudioPlayer();

  bool _isRecording = false;
  bool _isPrepared = false;
  DateTime? _startTime;
  String? _currentFilePath;
  String _currentContactNumber = 'Unknown';

  bool get isRecording => _isRecording;

  /// Pre-warms the notice player when the phone is ringing.
  Future<void> prepareForCall() async {
    if (_isPrepared || _isRecording) return;
    try {
      await _noticePlayer.setAsset(AppConstants.noticeAudioAsset);
      _isPrepared = true;
    } catch (_) {
      // Non-fatal if asset preload fails.
    }
  }

  /// Starts recording to app-private storage.
  /// Throws [StateError] if storage is critically low or permission is missing.
  Future<void> startRecording({
    required String contactNumber,
    required AudioQuality quality,
    required bool playNotice,
  }) async {
    if (_isRecording) return;

    final hasSpace = await StorageHelper.hasEnoughStorage();
    if (!hasSpace) {
      throw StateError(
        'Insufficient storage space (less than 50 MB free). Recording aborted.',
      );
    }

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw StateError('Microphone permission not granted.');
    }

    final now = DateTime.now();
    final filePath = await StorageHelper.buildRecordingFilePath(
      contactNumber,
      now,
    );

    final config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: quality.bitRate,
      sampleRate: quality.sampleRate,
      numChannels: 1,
    );

    await _recorder.start(config, path: filePath);
    _isRecording = true;
    _startTime = now;
    _currentFilePath = filePath;
    _currentContactNumber =
        contactNumber.isEmpty ? 'Unknown' : contactNumber;

    if (playNotice) {
      await _playConsentNotice();
    }
  }

  Future<void> _playConsentNotice() async {
    try {
      if (!_isPrepared) {
        await _noticePlayer.setAsset(AppConstants.noticeAudioAsset);
      }
      await _noticePlayer.seek(Duration.zero);
      await _noticePlayer.play();
    } catch (_) {
      // Do not fail the call recording if notice playback fails.
    } finally {
      _isPrepared = false;
    }
  }

  /// Stops recording and returns the [CallRecording] metadata, or null if
  /// no recording was active.
  Future<CallRecording?> stopRecording() async {
    if (!_isRecording) return null;

    final path = await _recorder.stop();
    _isRecording = false;
    _isPrepared = false;

    final endTime = DateTime.now();
    final startTime = _startTime ?? endTime;
    final durationSeconds = endTime.difference(startTime).inSeconds.clamp(1, 86400);
    final finalPath = path ?? _currentFilePath;

    _startTime = null;
    _currentFilePath = null;

    if (finalPath == null) return null;

    final file = File(finalPath);
    final sizeBytes = await file.exists() ? await file.length() : 0;

    return CallRecording(
      contactName: '',
      contactNumber: _currentContactNumber,
      durationSeconds: durationSeconds,
      timestamp: startTime,
      filePath: finalPath,
      fileSizeBytes: sizeBytes,
    );
  }

  Future<void> dispose() async {
    await _recorder.dispose();
    await _noticePlayer.dispose();
  }
}

