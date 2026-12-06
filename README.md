# Caller Recorder (Personal Sideloaded Android App)

A personal-use Android call recorder built with Flutter using a clean, layered architecture.

## Architecture

- `lib/core/` — constants, formatters, storage & low-space checks, runtime permissions with rationale dialogs
- `lib/domain/` — `CallRecording`, `CallEvent`, and `RecordingRepository` interface
- `lib/data/` — SQLite persistence (`sqflite`), local file management, `SharedPreferences`
- `lib/services/` — `CallDetectionService` (`phone_state`), `RecordingService` (`record` + `just_audio`), `NotificationService` (`flutter_foreground_task`), `AudioManagerService` (MethodChannel for `AudioManager`)
- `lib/presentation/` — `RecordingProvider` (`provider`) and Material 3 UI (`HomeScreen`, `PlayerScreen`, `SettingsScreen`)

## Customizing the Consent Notice

A placeholder chime is bundled at `assets/audio/recording_notice.wav`. Replace this file with your own spoken recording (e.g., *"This call is being recorded"*) in WAV format before building.

## Building the APK

1. Ensure Flutter SDK (3.19+) and Android SDK (API 35) are installed.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Build the release APK:
   ```bash
   flutter build apk --release
   ```
   The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

## Sideloading onto Android

### Option A: Using ADB (USB Debugging)
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Option B: Direct Transfer
1. Copy `app-release.apk` to your phone.
2. Open it from your file manager and allow **Install unknown apps** if prompted.

## Required Permissions

On first launch, the app requests:
- **Microphone** (`RECORD_AUDIO`)
- **Phone State & Call Log** (`READ_PHONE_STATE`, `READ_CALL_LOG`)
- **Notifications** (`POST_NOTIFICATIONS` on Android 13+)

On Android 10+, the app automatically enables speakerphone (`MODE_IN_CALL`) during active calls so both sides of the conversation can be captured via the microphone.

