import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../services/storage/hive_service.dart';

/// User-created playlists, persisted locally in Hive.
final playlistsProvider =
    StateNotifierProvider<PlaylistsController, List<Playlist>>(
        (ref) => PlaylistsController());

class PlaylistsController extends StateNotifier<List<Playlist>> {
  PlaylistsController() : super(HiveService.instance.allPlaylists);

  void _refresh() => state = HiveService.instance.allPlaylists;

  Playlist? byId(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Creates an empty playlist and returns it.
  Future<Playlist> create(String title, {List<Track> tracks = const []}) async {
    final playlist = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'New Playlist' : title.trim(),
      curator: 'You',
      artwork: tracks.isNotEmpty ? tracks.first.artwork : '',
      tracks: tracks,
    );
    await HiveService.instance.putPlaylist(playlist);
    _refresh();
    return playlist;
  }

  Future<void> delete(String id) async {
    await HiveService.instance.deletePlaylist(id);
    _refresh();
  }

  Future<void> addTrack(String playlistId, Track track) async {
    final pl = byId(playlistId);
    if (pl == null) return;
    if (pl.tracks.any((t) => t.id == track.id)) return; // no dupes
    final updated = _copyWithTracks(pl, [...pl.tracks, track]);
    await HiveService.instance.putPlaylist(updated);
    _refresh();
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    final pl = byId(playlistId);
    if (pl == null) return;
    final updated =
        _copyWithTracks(pl, pl.tracks.where((t) => t.id != trackId).toList());
    await HiveService.instance.putPlaylist(updated);
    _refresh();
  }

  Future<void> reorder(String playlistId, int oldIndex, int newIndex) async {
    final pl = byId(playlistId);
    if (pl == null) return;
    final tracks = [...pl.tracks];
    if (oldIndex < 0 || oldIndex >= tracks.length) return;
    final moved = tracks.removeAt(oldIndex);
    tracks.insert(newIndex.clamp(0, tracks.length), moved);
    await HiveService.instance.putPlaylist(_copyWithTracks(pl, tracks));
    _refresh();
  }

  Playlist _copyWithTracks(Playlist pl, List<Track> tracks) => Playlist(
        id: pl.id,
        title: pl.title,
        description: pl.description,
        artwork: tracks.isNotEmpty ? tracks.first.artwork : pl.artwork,
        curator: pl.curator,
        tracks: tracks,
      );
}
