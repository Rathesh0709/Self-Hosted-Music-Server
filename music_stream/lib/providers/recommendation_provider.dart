import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/album.dart';
import '../models/playlist.dart';
import '../models/track.dart';
import '../services/storage/hive_service.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

/// Home-screen discovery feeds. Each is independent and lazy so sections can
/// load (and shimmer) on their own.
final popularAlbumsProvider = FutureProvider<List<Album>>(
    (ref) => ref.watch(albumRepositoryProvider).popularAlbums());

final newReleasesProvider = FutureProvider<List<Album>>(
    (ref) => ref.watch(albumRepositoryProvider).newReleases());

final recommendedTracksProvider = FutureProvider<List<Track>>(
    (ref) => ref.watch(albumRepositoryProvider).recommended());

final hindiSongsProvider = FutureProvider<List<Track>>(
    (ref) => ref.watch(albumRepositoryProvider).hindiSongs());

final englishSongsProvider = FutureProvider<List<Track>>(
    (ref) => ref.watch(albumRepositoryProvider).englishSongs());

final featuredPlaylistsProvider = FutureProvider<List<Playlist>>(
    (ref) => ref.watch(albumRepositoryProvider).featuredPlaylists());

/// Personalized "Because you listened to {X}" feed, seeded by the most recently
/// played track and powered by the backend related-songs endpoint. Rebuilds
/// when recently-played changes, so the home feels dynamic (Spotify-style).
final becauseYouListenedProvider =
    FutureProvider.autoDispose<BecauseYouListened?>((ref) async {
  final recent = ref.watch(recentlyPlayedProvider);
  if (recent.isEmpty) return null;
  final seed = recent.first;
  final tracks = await ref.read(searchRepositoryProvider).relatedTracks(seed);
  final fresh = tracks.where((t) => t.id != seed.id).toList();
  if (fresh.isEmpty) return null;
  return BecauseYouListened(seed: seed, tracks: fresh);
});

class BecauseYouListened {
  const BecauseYouListened({required this.seed, required this.tracks});
  final Track seed;
  final List<Track> tracks;
}

/// Recently played — account-level (universal across devices / web), backed by
/// a local Hive cache for instant startup and offline use.
///
/// Order of operations:
///   * seed from the local cache (instant),
///   * pull the account history from the backend on launch and after login,
///   * on every play, write locally AND record to the backend.
final recentlyPlayedProvider =
    StateNotifierProvider<RecentlyPlayedController, List<Track>>(
        (ref) => RecentlyPlayedController(ref));

class RecentlyPlayedController extends StateNotifier<List<Track>>
    with WidgetsBindingObserver {
  RecentlyPlayedController(this._ref)
      : super(HiveService.instance.recentlyPlayed) {
    _syncFromServer();
    // Re-pull when a user signs in (so their history follows the account).
    _ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.isAuthenticated && prev?.isAuthenticated != true) {
        _syncFromServer();
      }
    });
    // Re-pull when the app returns to the foreground, so history written on
    // another device shows up without needing a re-login.
    WidgetsBinding.instance.addObserver(this);
  }

  final Ref _ref;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncFromServer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Fetches the account history and merges it ahead of the local cache.
  Future<void> _syncFromServer() async {
    final server = await _ref.read(historyRepositoryProvider).fetch();
    if (server.isEmpty) return;
    // Server order is authoritative; keep any local-only tracks after it.
    final byId = <String, Track>{};
    for (final t in server) {
      byId[t.id] = t;
    }
    for (final t in state) {
      byId.putIfAbsent(t.id, () => t);
    }
    state = byId.values.toList();
    // Mirror into the local cache (oldest first so move-to-front keeps order).
    for (final t in server.reversed) {
      await HiveService.instance.addRecentlyPlayed(t);
    }
  }

  /// Records a play: local cache + state + best-effort backend sync.
  ///
  /// On-device imported files (id `local_…`) stay device-local — they are not
  /// synced to the account, so they don't leak into other devices' history.
  Future<void> record(Track track) async {
    await HiveService.instance.addRecentlyPlayed(track);
    state = HiveService.instance.recentlyPlayed;
    if (track.id.startsWith('local_')) return;
    await _ref.read(historyRepositoryProvider).add(track);
  }

  void refresh() => state = HiveService.instance.recentlyPlayed;
}
