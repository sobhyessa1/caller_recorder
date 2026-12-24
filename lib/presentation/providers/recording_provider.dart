import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants.dart';
import '../../core/permissions_helper.dart';
import '../../data/preferences/app_preferences.dart';
import '../../domain/models/call_event.dart';
import '../../domain/models/call_recording.dart';
import '../../domain/repositories/recording_repository.dart';
import '../../services/audio_manager_service.dart';
import '../../services/call_detection_service.dart';
import '../../services/notification_service.dart';
import '../../services/recording_service.dart';

/// Central state manager for recordings, call detection, and app settings.
class RecordingProvider extends ChangeNotifier {
  RecordingProvider({
    required RecordingRepository repository,
    required AppPreferences preferences,
    required CallDetectionService callDetectionService,
    required RecordingService recordingService,
    required NotificationService notificationService,
    required AudioManagerService audioManagerService,
  })  : _repository = repository,
        _preferences = preferences,
        _callDetectionService = callDetectionService,
        _recordingService = recordingService,
        _notificationService = notificationService,
        _audioManagerService = audioManagerService;

  final RecordingRepository _repository;
  final AppPreferences _preferences;
  final CallDetectionService _callDetectionService;
  final RecordingService _recordingService;
  final NotificationService _notificationService;
  final AudioManagerService _audioManagerService;

  StreamSubscription<CallEvent>? _callSub;

  List<CallRecording> _recordings = [];
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isRecording = false;
  String? _activeCallNumber;
  String? _errorMessage;
  int _totalStorageBytes = 0;
  bool _accessibilityEnabled = false;
  Map<Permission, PermissionStatus> _permissionStatuses = {};

  List<CallRecording> get recordings => _recordings;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isRecording => _isRecording;
  String? get activeCallNumber => _activeCallNumber;
  String? get errorMessage => _errorMessage;
  int get totalStorageBytes => _totalStorageBytes;
  bool get accessibilityEnabled => _accessibilityEnabled;
  Map<Permission, PermissionStatus> get permissionStatuses =>
      _permissionStatuses;

  bool get autoRecordEnabled => _preferences.autoRecordEnabled;
  AudioQuality get audioQuality => _preferences.audioQuality;
  CallAudioSource get audioSource => _preferences.audioSource;
  bool get playNoticeEnabled => _preferences.playNoticeEnabled;
  bool get autoSpeakerEnabled => _preferences.autoSpeakerEnabled;

  bool get hasCorePermissions {
    final mic = _permissionStatuses[Permission.microphone]?.isGranted ?? false;
    final phone = _permissionStatuses[Permission.phone]?.isGranted ?? false;
    return mic && phone;
  }

  Future<void> initialize() async {
    _notificationService.init(onStopPressed: stopCurrentRecording);
    await refreshPermissions();
    await refreshAccessibilityStatus();
    await loadRecordings();

    _callSub = _callDetectionService.callEvents.listen(_handleCallEvent);
    if (hasCorePermissions) {
      _callDetectionService.startListening();
      if (autoRecordEnabled) {
        unawaited(_notificationService.startStandbyService());
      }
    }
  }

  Future<void> refreshPermissions() async {
    _permissionStatuses = await PermissionsHelper.checkAllStatuses();
    if (hasCorePermissions) {
      _callDetectionService.startListening();
      if (autoRecordEnabled) {
        unawaited(_notificationService.startStandbyService());
      }
    }
    notifyListeners();
  }

  Future<void> refreshAccessibilityStatus() async {
    _accessibilityEnabled = await _audioManagerService.isAccessibilityEnabled();
    notifyListeners();
  }

  Future<void> openAccessibilitySettings() async {
    await _audioManagerService.openAccessibilitySettings();
  }

  Future<void> loadRecordings() async {
    _isLoading = true;
    notifyListeners();
    try {
      _recordings = await _repository.getAllRecordings(
        searchQuery: _searchQuery,
      );
      _totalStorageBytes = await _repository.getTotalStorageBytes();
    } catch (e) {
      _errorMessage = 'Failed to load recordings: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadRecordings();
  }

  Future<void> startManualRecording() async {
    await _startCallRecording('Manual Test');
  }

  Future<void> _handleCallEvent(CallEvent event) async {
    if (!autoRecordEnabled) return;

    switch (event.state) {
      case CallState.ringing:
        await _recordingService.prepareForCall();
        break;

      case CallState.offhook:
        // Allow Android's telephony audio route to settle before grabbing the mic.
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (_callDetectionService.isCallActive && !_isRecording) {
          await _startCallRecording(event.phoneNumber ?? 'Unknown');
        }
        break;

      case CallState.idle:
        await stopCurrentRecording();
        break;
    }
  }

  Future<void> _startCallRecording(String contactNumber) async {
    if (_isRecording) return;

    final isManual = contactNumber == 'Manual Test';
    try {
      _errorMessage = null;
      if (!isManual) {
        final headsetConnected =
            await _audioManagerService.isHeadsetConnected();
        if (headsetConnected) {
          _errorMessage =
              'Headset/headphones detected — call audio may be silent unless you disconnect them.';
        }
        if (autoSpeakerEnabled && !headsetConnected) {
          await _audioManagerService.enableSpeakerphone();
        }
      }
      await _notificationService.startRecordingNotification(
        contactLabel: contactNumber,
      );
      await _recordingService.startRecording(
        contactNumber: contactNumber,
        quality: audioQuality,
        playNotice: playNoticeEnabled && !isManual,
        audioSource: audioSource,
      );
      _isRecording = true;
      _activeCallNumber = contactNumber;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Recording failed: $e';
      await _notificationService.stopRecordingNotification();
      await _audioManagerService.restoreAudioState();
      _isRecording = false;
      _activeCallNumber = null;
      notifyListeners();
    }
  }

  Future<void> stopCurrentRecording() async {
    if (!_isRecording) return;

    try {
      final result = await _recordingService.stopRecording();
      if (result != null) {
        await _repository.saveRecording(result.recording);
        if (result.isSilent) {
          _errorMessage =
              'Recorded audio appears silent (peak: ${result.maxAmplitude}, '
              'source: ${result.audioSource}). Try another Audio Source or '
              'enable Accessibility Helper in Settings.';
        }
      }
    } catch (e) {
      _errorMessage = 'Error saving recording: $e';
    } finally {
      await _notificationService.stopRecordingNotification();
      await _audioManagerService.restoreAudioState();
      _isRecording = false;
      _activeCallNumber = null;
      await loadRecordings();
    }
  }

  Future<void> deleteRecording(CallRecording recording) async {
    await _repository.deleteRecording(recording);
    await loadRecordings();
  }

  Future<int> clearOldRecordings(Duration age) async {
    final count = await _repository.deleteRecordingsOlderThan(age);
    await loadRecordings();
    return count;
  }

  Future<void> setAutoRecordEnabled(bool value) async {
    await _preferences.setAutoRecordEnabled(value);
    notifyListeners();
  }

  Future<void> setAudioQuality(AudioQuality quality) async {
    await _preferences.setAudioQuality(quality);
    notifyListeners();
  }

  Future<void> setAudioSource(CallAudioSource source) async {
    await _preferences.setAudioSource(source);
    notifyListeners();
  }

  Future<void> setPlayNoticeEnabled(bool value) async {
    await _preferences.setPlayNoticeEnabled(value);
    notifyListeners();
  }

  Future<void> setAutoSpeakerEnabled(bool value) async {
    await _preferences.setAutoSpeakerEnabled(value);
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _callSub?.cancel();
    _callDetectionService.dispose();
    _recordingService.dispose();
    super.dispose();
  }
}

