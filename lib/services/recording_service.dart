import 'dart:io';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

import '../core/constants.dart';
import '../core/storage_helper.dart';
import '../domain/models/call_recording.dart';

/// Result returned when stopping a recording, including silence diagnostics.
class RecordingStopResult {
  const RecordingStopResult({
    required this.recording,
    required this.isSilent,
    required this.maxAmplitude,
    required this.audioSource,
  });

  final CallRecording recording;
  final bool isSilent;
  final int maxAmplitude;
  final String audioSource;
}

/// Handles audio recording (AAC/M4A, mono) using a native Android
/// `MediaRecorder` channel (for selectable AudioSource + silence detection)
/// with a fallback to the `record` package, and plays the optional consent
/// notice.
class RecordingService {
  static const MethodChannel _audioChannel =
      MethodChannel(AppConstants.audioChannel);

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _noticePlayer = AudioPlayer();

  bool _isRecording = false;
  bool _usingNativeRecorder = false;
  bool _isPrepared = false;
  DateTime? _startTime;
  String? _currentFilePath;
  String _currentContactNumber = 'Unknown';
  String _activeAudioSource = CallAudioSource.voiceRecognition.key;

  bool get isRecording => _isRecording;
  String get activeAudioSource => _activeAudioSource;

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
    CallAudioSource audioSource = CallAudioSource.voiceRecognition,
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

    if (Platform.isAndroid) {
      try {
        final usedSource = await _audioChannel.invokeMethod<String>(
          'startNativeRecording',
          <String, dynamic>{
            'filePath': filePath,
            'bitRate': quality.bitRate,
            'sampleRate': quality.sampleRate,
            'audioSource': audioSource.key,
          },
        );
        _usingNativeRecorder = true;
        _activeAudioSource = usedSource ?? audioSource.key;
      } on MissingPluginException {
        await _startFallbackRecorder(filePath, quality);
        _usingNativeRecorder = false;
        _activeAudioSource = 'mic';
      }
    } else {
      await _startFallbackRecorder(filePath, quality);
      _usingNativeRecorder = false;
      _activeAudioSource = 'mic';
    }

    _isRecording = true;
    _startTime = now;
    _currentFilePath = filePath;
    _currentContactNumber =
        contactNumber.isEmpty ? 'Unknown' : contactNumber;

    if (playNotice) {
      await _playConsentNotice();
    }
  }

  Future<void> _startFallbackRecorder(
    String filePath,
    AudioQuality quality,
  ) async {
    final config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: quality.bitRate,
      sampleRate: quality.sampleRate,
      numChannels: 1,
    );
    await _recorder.start(config, path: filePath);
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

  /// Stops recording and returns the [RecordingStopResult], or null if no
  /// recording was active.
  Future<RecordingStopResult?> stopRecording() async {
    if (!_isRecording) return null;

    String? path;
    bool isSilent = false;
    int maxAmplitude = -1;
    String usedSource = _activeAudioSource;

    if (_usingNativeRecorder) {
      final result = await _audioChannel.invokeMapMethod<String, dynamic>(
        'stopNativeRecording',
      );
      path = result?['filePath'] as String?;
      isSilent = result?['isSilent'] as bool? ?? false;
      maxAmplitude = (result?['maxAmplitude'] as num?)?.toInt() ?? 0;
      usedSource = (result?['audioSource'] as String?) ?? _activeAudioSource;
    } else {
      path = await _recorder.stop();
    }

    _isRecording = false;
    _usingNativeRecorder = false;
    _isPrepared = false;

    final endTime = DateTime.now();
    final startTime = _startTime ?? endTime;
    final durationSeconds =
        endTime.difference(startTime).inSeconds.clamp(1, 86400);
    final finalPath = path ?? _currentFilePath;

    _startTime = null;
    _currentFilePath = null;

    if (finalPath == null) return null;

    final file = File(finalPath);
    final sizeBytes = await file.exists() ? await file.length() : 0;

    return RecordingStopResult(
      recording: CallRecording(
        contactName: '',
        contactNumber: _currentContactNumber,
        durationSeconds: durationSeconds,
        timestamp: startTime,
        filePath: finalPath,
        fileSizeBytes: sizeBytes,
      ),
      isSilent: isSilent,
      maxAmplitude: maxAmplitude,
      audioSource: usedSource,
    );
  }

  Future<void> dispose() async {
    if (_usingNativeRecorder) {
      try {
        await _audioChannel.invokeMethod<dynamic>('stopNativeRecording');
      } catch (_) {}
    }
    await _recorder.dispose();
    await _noticePlayer.dispose();
  }
}
