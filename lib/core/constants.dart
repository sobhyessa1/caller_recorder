/// Application-wide constants.
class AppConstants {
  AppConstants._();

  // MethodChannel
  static const String audioChannel = 'com.example.caller_recorder/audio';

  // Database
  static const String databaseName = 'caller_recorder.db';
  static const int databaseVersion = 1;
  static const String recordingsTable = 'recordings';

  // Preferences Keys
  static const String prefAutoRecord = 'auto_record_enabled';
  static const String prefAudioQuality = 'audio_quality';
  static const String prefPlayNotice = 'play_notice_enabled';
  static const String prefAutoSpeaker = 'auto_speaker_enabled';
  static const String prefAudioSource = 'call_audio_source';

  // Storage
  static const String recordingsFolderName = 'recordings';
  static const int minRequiredStorageBytes = 50 * 1024 * 1024; // 50 MB

  // Assets
  static const String noticeAudioAsset = 'assets/audio/recording_notice.wav';

  // Foreground Notification
  static const String notificationChannelId = 'call_recording_channel';
  static const String notificationChannelName = 'Call Recording';
  static const String notificationChannelDesc =
      'Shows when a phone call is actively being recorded.';
  static const String stopActionId = 'stop_recording_action';
}

/// Supported audio quality presets for AAC/M4A recording.
enum AudioQuality {
  low(label: 'Low (64 kbps)', bitRate: 64000, sampleRate: 44100),
  medium(label: 'Medium (128 kbps)', bitRate: 128000, sampleRate: 44100),
  high(label: 'High (192 kbps)', bitRate: 192000, sampleRate: 44100);

  const AudioQuality({
    required this.label,
    required this.bitRate,
    required this.sampleRate,
  });

  final String label;
  final int bitRate;
  final int sampleRate;

  static AudioQuality fromName(String? name) {
    return AudioQuality.values.firstWhere(
      (q) => q.name == name,
      orElse: () => AudioQuality.medium,
    );
  }
}

/// Supported Android MediaRecorder.AudioSource strategies for call capture.
enum CallAudioSource {
  voiceRecognition(
    key: 'voice_recognition',
    label: 'Voice Recognition (Recommended)',
    description: 'Best workaround on Android 10–16 with Accessibility enabled',
  ),
  voiceCommunication(
    key: 'voice_communication',
    label: 'Voice Communication',
    description: 'Tuned for call/VoIP audio routing on many MediaTek/Infinix phones',
  ),
  voiceCall(
    key: 'voice_call',
    label: 'Voice Call (System / Root)',
    description: 'Captures both call sides directly if device firmware allows it',
  ),
  unprocessed(
    key: 'unprocessed',
    label: 'Unprocessed',
    description: 'Raw mic signal without DSP echo/noise muting',
  ),
  mic(
    key: 'mic',
    label: 'Standard Microphone',
    description: 'Default mic capture (often muted during calls on Android 10+)',
  );

  const CallAudioSource({
    required this.key,
    required this.label,
    required this.description,
  });

  final String key;
  final String label;
  final String description;

  static CallAudioSource fromKey(String? key) {
    return CallAudioSource.values.firstWhere(
      (s) => s.key == key,
      orElse: () => CallAudioSource.voiceRecognition,
    );
  }
}

