import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/preferences/app_preferences.dart';
import 'data/repositories/local_recording_repository.dart';
import 'presentation/providers/recording_provider.dart';
import 'presentation/screens/home_screen.dart';
import 'services/audio_manager_service.dart';
import 'services/call_detection_service.dart';
import 'services/notification_service.dart';
import 'services/recording_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final preferences = await AppPreferences.create();
  final repository = LocalRecordingRepository();

  final recordingProvider = RecordingProvider(
    repository: repository,
    preferences: preferences,
    callDetectionService: CallDetectionService(),
    recordingService: RecordingService(),
    notificationService: NotificationService(),
    audioManagerService: AudioManagerService(),
  );

  await recordingProvider.initialize();

  runApp(
    ChangeNotifierProvider<RecordingProvider>.value(
      value: recordingProvider,
      child: const CallerRecorderApp(),
    ),
  );
}

class CallerRecorderApp extends StatelessWidget {
  const CallerRecorderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Caller Recorder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const HomeScreen(),
    );
  }
}

