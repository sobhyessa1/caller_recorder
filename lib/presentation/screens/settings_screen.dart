import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/permissions_helper.dart';
import '../providers/recording_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecordingProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _SectionHeader(title: 'Recording'),
          SwitchListTile(
            title: const Text('Auto-record calls'),
            subtitle: const Text(
              'Automatically record incoming and outgoing calls',
            ),
            value: provider.autoRecordEnabled,
            onChanged: provider.setAutoRecordEnabled,
          ),
          SwitchListTile(
            title: const Text('Auto-enable speakerphone'),
            subtitle: const Text(
              'Routes call audio to speaker for reliable capture on Android 10+',
            ),
            value: provider.autoSpeakerEnabled,
            onChanged: provider.setAutoSpeakerEnabled,
          ),
          SwitchListTile(
            title: const Text('Play consent notice'),
            subtitle: const Text(
              'Plays the pre-recorded notice at the start of each call',
            ),
            value: provider.playNoticeEnabled,
            onChanged: provider.setPlayNoticeEnabled,
          ),
          ListTile(
            title: const Text('Audio quality'),
            subtitle: Text(provider.audioQuality.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showQualityPicker(context, provider),
          ),
          ListTile(
            title: const Text('Audio source (Android workaround)'),
            subtitle: Text(provider.audioSource.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAudioSourcePicker(context, provider),
          ),
          ListTile(
            leading: Icon(
              provider.accessibilityEnabled
                  ? Icons.check_circle_outline
                  : Icons.accessibility_new,
              color: provider.accessibilityEnabled
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
            title: const Text('Accessibility Helper'),
            subtitle: Text(
              provider.accessibilityEnabled
                  ? 'Enabled — helps keep call mic active'
                  : 'Tap to enable Caller Recorder Helper in Android Settings',
            ),
            trailing: const Icon(Icons.open_in_new),
            onTap: () async {
              await provider.openAccessibilitySettings();
              await Future<void>.delayed(const Duration(milliseconds: 500));
              await provider.refreshAccessibilityStatus();
            },
          ),
          const Divider(),
          _SectionHeader(title: 'Storage'),
          ListTile(
            title: const Text('Used by recordings'),
            subtitle: Text(
              '${provider.recordings.length} files • '
              '${Formatters.formatFileSize(provider.totalStorageBytes)}',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Clear old recordings'),
            subtitle: const Text('Delete recordings older than 30 days'),
            onTap: () => _confirmClearOld(context, provider),
          ),
          const Divider(),
          _SectionHeader(title: 'Permissions'),
          ...PermissionsHelper.requiredPermissions.map((info) {
            final status = provider.permissionStatuses[info.permission];
            final granted = status?.isGranted ?? false;
            return ListTile(
              leading: Icon(
                granted ? Icons.check_circle_outline : Icons.error_outline,
                color: granted
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              title: Text(info.title),
              subtitle: Text(granted ? 'Granted' : 'Tap to grant'),
              onTap: () async {
                await PermissionsHelper.requestWithRationale(context, info);
                if (context.mounted) {
                  await provider.refreshPermissions();
                }
              },
            );
          }),
          ListTile(
            leading: const Icon(Icons.settings_applications_outlined),
            title: const Text('Open Android App Settings'),
            onTap: openAppSettings,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _showQualityPicker(
    BuildContext context,
    RecordingProvider provider,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Audio Quality'),
        children: AudioQuality.values.map((quality) {
          return RadioListTile<AudioQuality>(
            title: Text(quality.label),
            value: quality,
            groupValue: provider.audioQuality,
            onChanged: (selected) {
              if (selected != null) {
                provider.setAudioQuality(selected);
              }
              Navigator.of(ctx).pop();
            },
          );
        }).toList(),
      ),
    );
  }

  Future<void> _showAudioSourcePicker(
    BuildContext context,
    RecordingProvider provider,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Recording Audio Source'),
        children: CallAudioSource.values.map((source) {
          return RadioListTile<CallAudioSource>(
            title: Text(source.label),
            subtitle: Text(source.description),
            value: source,
            groupValue: provider.audioSource,
            onChanged: (selected) {
              if (selected != null) {
                provider.setAudioSource(selected);
              }
              Navigator.of(ctx).pop();
            },
          );
        }).toList(),
      ),
    );
  }

  Future<void> _confirmClearOld(
    BuildContext context,
    RecordingProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Old Recordings?'),
        content: const Text(
          'This will permanently delete all recordings older than 30 days.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final deleted =
          await provider.clearOldRecordings(const Duration(days: 30));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted $deleted old recording(s).')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

