import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Represents a runtime permission with a user-friendly title and rationale.
class AppPermissionInfo {
  const AppPermissionInfo({
    required this.permission,
    required this.title,
    required this.rationale,
  });

  final Permission permission;
  final String title;
  final String rationale;
}

/// Handles checking and requesting all required runtime permissions.
class PermissionsHelper {
  PermissionsHelper._();

  static final List<AppPermissionInfo> requiredPermissions = [
    const AppPermissionInfo(
      permission: Permission.microphone,
      title: 'Microphone (RECORD_AUDIO)',
      rationale:
          'Required to capture call audio through the microphone and speakerphone.',
    ),
    const AppPermissionInfo(
      permission: Permission.phone,
      title: 'Phone State & Call Log',
      rationale:
          'Required to detect when a call starts, rings, or ends, and to identify the caller number.',
    ),
    const AppPermissionInfo(
      permission: Permission.notification,
      title: 'Notifications (Android 13+)',
      rationale:
          'Required to display the persistent "Recording call..." foreground service notification.',
    ),
  ];

  /// Returns a map of each required permission to its current [PermissionStatus].
  static Future<Map<Permission, PermissionStatus>> checkAllStatuses() async {
    final statuses = <Permission, PermissionStatus>{};
    for (final info in requiredPermissions) {
      statuses[info.permission] = await info.permission.status;
    }
    return statuses;
  }

  /// Returns true if all core permissions (microphone & phone) are granted.
  static Future<bool> hasCorePermissions() async {
    final mic = await Permission.microphone.isGranted;
    final phone = await Permission.phone.isGranted;
    return mic && phone;
  }

  /// Requests a single permission, showing a rationale dialog if needed,
  /// or offering to open app settings if permanently denied.
  static Future<PermissionStatus> requestWithRationale(
    BuildContext context,
    AppPermissionInfo info,
  ) async {
    var status = await info.permission.status;
    if (status.isGranted) return status;

    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        await _showSettingsDialog(context, info);
      }
      return await info.permission.status;
    }

    if (context.mounted) {
      final shouldRequest = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(info.title),
          content: Text(info.rationale),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Not Now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );

      if (shouldRequest != true) return status;
    }

    status = await info.permission.request();
    if (status.isPermanentlyDenied && context.mounted) {
      await _showSettingsDialog(context, info);
    }
    return status;
  }

  /// Requests all missing permissions sequentially with rationale dialogs.
  static Future<bool> requestAllMissing(BuildContext context) async {
    for (final info in requiredPermissions) {
      final status = await info.permission.status;
      if (!status.isGranted && context.mounted) {
        await requestWithRationale(context, info);
      }
    }
    return hasCorePermissions();
  }

  static Future<void> _showSettingsDialog(
    BuildContext context,
    AppPermissionInfo info,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${info.title} Required'),
        content: Text(
          '${info.rationale}\n\nThis permission was permanently denied. Please enable it in App Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}

