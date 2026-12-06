import 'package:flutter/services.dart';

import '../core/constants.dart';

/// Controls Android [AudioManager] via platform channel to route call audio
/// through the speakerphone for reliable mic+speaker capture on Android 10+.
class AudioManagerService {
  static const MethodChannel _channel = MethodChannel(AppConstants.audioChannel);

  Future<bool> enableSpeakerphone() async {
    try {
      final result = await _channel.invokeMethod<bool>('enableSpeakerphone');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> restoreAudioState() async {
    try {
      await _channel.invokeMethod<bool>('restoreAudioState');
    } on PlatformException {
      // Ignore if already restored or unavailable.
    }
  }
}

