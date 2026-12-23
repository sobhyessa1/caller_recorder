import 'dart:async';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../core/constants.dart';

/// Top-level callback required by `flutter_foreground_task`.
@pragma('vm:entry-point')
void startForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(_RecordingTaskHandler());
}

class _RecordingTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp) async {}

  @override
  void onNotificationButtonPressed(String id) {
    if (id == AppConstants.stopActionId) {
      FlutterForegroundTask.sendDataToMain(AppConstants.stopActionId);
    }
  }
}

/// Manages the Android foreground service and persistent notification
/// while a call is being recorded.
class NotificationService {
  bool _initialized = false;

  void init({required void Function() onStopPressed}) {
    if (_initialized) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: AppConstants.notificationChannelId,
        channelName: AppConstants.notificationChannelName,
        channelDescription: AppConstants.notificationChannelDesc,
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
      ),
    );

    FlutterForegroundTask.addTaskDataCallback((data) {
      if (data == AppConstants.stopActionId) {
        onStopPressed();
      }
    });

    _initialized = true;
  }

  Future<void> startStandbyService() async {
    try {
      if (await FlutterForegroundTask.isRunningService) {
        return;
      }
      await FlutterForegroundTask.startService(
        serviceId: 1001,
        notificationTitle: 'Caller Recorder',
        notificationText: 'Ready to record calls automatically',
        callback: startForegroundCallback,
      );
    } catch (_) {
      // Non-fatal in unit tests or unsupported environments.
    }
  }

  Future<void> startRecordingNotification({String? contactLabel}) async {
    final text = contactLabel != null && contactLabel.isNotEmpty
        ? 'Recording call with $contactLabel'
        : 'Recording call...';

    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: 'Recording call...',
          notificationText: text,
          notificationButtons: const [
            NotificationButton(
              id: AppConstants.stopActionId,
              text: 'Stop',
            ),
          ],
        );
      } else {
        await FlutterForegroundTask.startService(
          serviceId: 1001,
          notificationTitle: 'Recording call...',
          notificationText: text,
          notificationButtons: const [
            NotificationButton(
              id: AppConstants.stopActionId,
              text: 'Stop',
            ),
          ],
          callback: startForegroundCallback,
        );
      }
    } catch (_) {
      // Do not block recording if Android restricts starting service from background.
    }
  }

  Future<void> stopRecordingNotification() async {
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: 'Caller Recorder',
          notificationText: 'Ready to record calls automatically',
          notificationButtons: const [],
        );
      }
    } catch (_) {
      // Non-fatal.
    }
  }
}

