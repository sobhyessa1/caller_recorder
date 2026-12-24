import 'package:flutter/services.dart';

import '../core/constants.dart';

/// Controls Android [AudioManager], headset checks, and AccessibilityService
/// helper state via the native platform channel.
class AudioManagerService {
  static const MethodChannel _channel = MethodChannel(AppConstants.audioChannel);

  Future<bool> enableSpeakerphone() async {
    try {
      final result = await _channel.invokeMethod<bool>('enableSpeakerphone');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> restoreAudioState() async {
    try {
      await _channel.invokeMethod<bool>('restoreAudioState');
    } on PlatformException {
      // Ignore if already restored or unavailable.
    } on MissingPluginException {
      // Ignore in unit tests or unsupported platforms.
    }
  }

  Future<bool> isHeadsetConnected() async {
    try {
      final result = await _channel.invokeMethod<bool>('isHeadsetConnected');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> isAccessibilityEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAccessibilityEnabled');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod<bool>('openAccessibilitySettings');
    } on PlatformException {
      // Ignore if unavailable.
    } on MissingPluginException {
      // Ignore in unsupported environments.
    }
  }
}
