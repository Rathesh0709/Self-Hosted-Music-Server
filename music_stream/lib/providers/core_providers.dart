import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/album_repository.dart';
import '../repositories/artist_repository.dart';
import '../repositories/download_repository.dart';
import '../repositories/history_repository.dart';
import '../repositories/podcast_repository.dart';
import '../repositories/search_repository.dart';
import '../services/api/api_client.dart';
import '../services/audio/audio_player_handler.dart';
import '../services/download/download_service.dart';

/// Set in `main()` after [AudioService.init] resolves the handler.
final audioHandlerProvider = Provider<AuraAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider must be overridden'),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final downloadServiceProvider =
    Provider<DownloadService>((ref) => DownloadService());

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------
final searchRepositoryProvider = Provider<SearchRepository>(
    (ref) => SearchRepository(ref.watch(apiClientProvider)));

final artistRepositoryProvider = Provider<ArtistRepository>(
    (ref) => ArtistRepository(ref.watch(apiClientProvider)));

final albumRepositoryProvider = Provider<AlbumRepository>(
    (ref) => AlbumRepository(ref.watch(apiClientProvider)));

final podcastRepositoryProvider = Provider<PodcastRepository>(
    (ref) => PodcastRepository(ref.watch(apiClientProvider)));

final historyRepositoryProvider = Provider<HistoryRepository>(
    (ref) => HistoryRepository(ref.watch(apiClientProvider)));

final downloadRepositoryProvider = Provider<DownloadRepository>(
    (ref) => DownloadRepository(ref.watch(downloadServiceProvider)));
