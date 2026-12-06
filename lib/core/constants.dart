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

