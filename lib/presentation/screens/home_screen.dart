import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/permissions_helper.dart';
import '../providers/recording_provider.dart';
import '../widgets/recording_tile.dart';
import 'player_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<RecordingProvider>();
      if (!provider.hasCorePermissions) {
        await PermissionsHelper.requestAllMissing(context);
        if (mounted) {
          await provider.refreshPermissions();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecordingProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Call Recordings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!provider.hasCorePermissions)
            MaterialBanner(
              backgroundColor: theme.colorScheme.errorContainer,
              content: Text(
                'Microphone and Phone permissions are required to record calls.',
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    await PermissionsHelper.requestAllMissing(context);
                    if (mounted) {
                      await provider.refreshPermissions();
                    }
                  },
                  child: const Text('Grant'),
                ),
              ],
            ),
          if (provider.isRecording)
            Container(
              width: double.infinity,
              color: theme.colorScheme.primaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.fiber_manual_record,
                      color: theme.colorScheme.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recording call: ${provider.activeCallNumber ?? "Active"}',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: provider.stopCurrentRecording,
                    child: const Text('Stop'),
                  ),
                ],
              ),
            ),
          if (provider.errorMessage != null)
            MaterialBanner(
              backgroundColor: theme.colorScheme.errorContainer,
              content: Text(
                provider.errorMessage!,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
              actions: [
                TextButton(
                  onPressed: provider.clearError,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search by contact or number...',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      provider.setSearchQuery('');
                    },
                  ),
              ],
              onChanged: provider.setSearchQuery,
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.recordings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.mic_none_rounded,
                              size: 64,
                              color: theme.colorScheme.outline,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              provider.searchQuery.isEmpty
                                  ? 'No recordings yet'
                                  : 'No matching recordings',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              provider.autoRecordEnabled
                                  ? 'Calls will be recorded automatically.'
                                  : 'Auto-record is currently turned off in Settings.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: provider.loadRecordings,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: provider.recordings.length,
                          itemBuilder: (context, index) {
                            final recording = provider.recordings[index];
                            return RecordingTile(
                              recording: recording,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PlayerScreen(recording: recording),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (provider.isRecording) {
            provider.stopCurrentRecording();
          } else {
            provider.startManualRecording();
          }
        },
        backgroundColor: provider.isRecording
            ? theme.colorScheme.error
            : theme.colorScheme.primary,
        foregroundColor: provider.isRecording
            ? theme.colorScheme.onError
            : theme.colorScheme.onPrimary,
        icon: Icon(provider.isRecording ? Icons.stop : Icons.mic),
        label: Text(provider.isRecording ? 'Stop' : 'Record'),
      ),
    );
  }
}

