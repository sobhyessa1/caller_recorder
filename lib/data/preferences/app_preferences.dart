import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';

/// Persists user settings via [SharedPreferences].
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static Future<AppPreferences> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppPreferences(prefs);
  }

  bool get autoRecordEnabled =>
      _prefs.getBool(AppConstants.prefAutoRecord) ?? true;

  Future<void> setAutoRecordEnabled(bool value) async {
    await _prefs.setBool(AppConstants.prefAutoRecord, value);
  }

  AudioQuality get audioQuality =>
      AudioQuality.fromName(_prefs.getString(AppConstants.prefAudioQuality));

  Future<void> setAudioQuality(AudioQuality quality) async {
    await _prefs.setString(AppConstants.prefAudioQuality, quality.name);
  }

  bool get playNoticeEnabled =>
      _prefs.getBool(AppConstants.prefPlayNotice) ?? true;

  Future<void> setPlayNoticeEnabled(bool value) async {
    await _prefs.setBool(AppConstants.prefPlayNotice, value);
  }

  bool get autoSpeakerEnabled =>
      _prefs.getBool(AppConstants.prefAutoSpeaker) ?? true;

  Future<void> setAutoSpeakerEnabled(bool value) async {
    await _prefs.setBool(AppConstants.prefAutoSpeaker, value);
  }

  CallAudioSource get audioSource =>
      CallAudioSource.fromKey(_prefs.getString(AppConstants.prefAudioSource));

  Future<void> setAudioSource(CallAudioSource source) async {
    await _prefs.setString(AppConstants.prefAudioSource, source.key);
  }
}

