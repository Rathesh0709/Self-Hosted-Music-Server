import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'providers/core_providers.dart';
import 'services/audio/audio_player_handler.dart';
import 'services/storage/hive_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Local storage (Hive) — favorites, downloads, recents, settings.
  await HiveService.instance.init();

  // Background audio handler (notification / lock screen / background play).
  final audioHandler = await AudioService.init(
    builder: AuraAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: AppConstants.audioNotificationChannelId,
      androidNotificationChannelName: AppConstants.audioNotificationChannelName,
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  // Restore the last listening session (queue + position) so reopening the app
  // shows and can resume what was playing — without auto-starting playback.
  await audioHandler.restoreSession();

  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const AuraApp(),
    ),
  );
}
