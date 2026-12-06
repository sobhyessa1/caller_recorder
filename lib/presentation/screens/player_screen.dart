import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/formatters.dart';
import '../../domain/models/call_recording.dart';
import '../providers/recording_provider.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.recording});

  final CallRecording recording;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final AudioPlayer _player = AudioPlayer();
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final file = File(widget.recording.filePath);
      if (!await file.exists()) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Recording file not found on device.';
        });
        return;
      }
      await _player.setFilePath(widget.recording.filePath);
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Unable to load audio: $e';
      });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _shareRecording() async {
    final file = File(widget.recording.filePath);
    if (!await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File no longer exists.')),
        );
      }
      return;
    }
    await Share.shareXFiles(
      [XFile(widget.recording.filePath)],
      text: 'Call recording: ${widget.recording.displayTitle}',
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Recording?'),
        content: const Text(
          'This will permanently delete the audio file from your device.',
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

    if (confirmed == true && mounted) {
      await _player.stop();
      await context.read<RecordingProvider>().deleteRecording(widget.recording);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rec = widget.recording;

    return Scaffold(
      appBar: AppBar(
        title: Text(rec.displayTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share',
            onPressed: _shareRecording,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.graphic_eq_rounded,
                size: 48,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              rec.displayTitle,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '${Formatters.formatDateTime(rec.timestamp)} • '
              '${Formatters.formatFileSize(rec.fileSizeBytes)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            if (_hasError)
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _errorMessage ?? 'Playback error',
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              )
            else ...[
              StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, posSnapshot) {
                  final position = posSnapshot.data ?? Duration.zero;
                  final total = _player.duration ??
                      Duration(seconds: rec.durationSeconds);
                  final maxMs = total.inMilliseconds > 0
                      ? total.inMilliseconds.toDouble()
                      : 1.0;
                  final currentMs = position.inMilliseconds
                      .clamp(0, maxMs.toInt())
                      .toDouble();

                  return Column(
                    children: [
                      Slider(
                        value: currentMs,
                        max: maxMs,
                        onChanged: (value) {
                          _player.seek(Duration(milliseconds: value.toInt()));
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(Formatters.formatDuration(position.inSeconds)),
                            Text(Formatters.formatDuration(total.inSeconds)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, stateSnapshot) {
                  final playerState = stateSnapshot.data;
                  final playing = playerState?.playing ?? false;
                  final completed = playerState?.processingState ==
                      ProcessingState.completed;

                  return FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                    icon: Icon(
                      completed
                          ? Icons.replay
                          : (playing ? Icons.pause : Icons.play_arrow),
                    ),
                    label: Text(
                      completed ? 'Replay' : (playing ? 'Pause' : 'Play'),
                    ),
                    onPressed: () {
                      if (completed) {
                        _player.seek(Duration.zero);
                        _player.play();
                      } else if (playing) {
                        _player.pause();
                      } else {
                        _player.play();
                      }
                    },
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
