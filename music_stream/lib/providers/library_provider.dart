import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/album.dart';
import '../models/playlist.dart';
import '../models/track.dart';
import '../services/storage/hive_service.dart';

/// Favorite tracks (persisted in Hive). Toggling updates state immediately.
final favoritesProvider =
    StateNotifierProvider<FavoritesController, List<Track>>(
        (ref) => FavoritesController());

class FavoritesController extends StateNotifier<List<Track>> {
  FavoritesController() : super(HiveService.instance.favorites);

  bool isFavorite(String id) => HiveService.instance.isFavorite(id);

  Future<void> toggle(Track track) async {
    await HiveService.instance.toggleFavorite(track);
    state = HiveService.instance.favorites;
  }
}

/// Albums saved to the library (shown as albums under Favorites, not as songs).
final savedAlbumsProvider =
    StateNotifierProvider<SavedAlbumsController, List<Album>>(
        (ref) => SavedAlbumsController());

class SavedAlbumsController extends StateNotifier<List<Album>> {
  SavedAlbumsController() : super(HiveService.instance.savedAlbums);

  bool isSaved(String id) => HiveService.instance.isAlbumSaved(id);

  Future<void> toggle(Album album) async {
    await HiveService.instance.toggleSavedAlbum(album);
    state = HiveService.instance.savedAlbums;
  }
}

/// Playlists saved to the library (shown as playlists under Favorites).
final savedPlaylistsProvider =
    StateNotifierProvider<SavedPlaylistsController, List<Playlist>>(
        (ref) => SavedPlaylistsController());

class SavedPlaylistsController extends StateNotifier<List<Playlist>> {
  SavedPlaylistsController() : super(HiveService.instance.savedPlaylists);

  bool isSaved(String id) => HiveService.instance.isPlaylistSaved(id);

  Future<void> toggle(Playlist playlist) async {
    await HiveService.instance.toggleSavedPlaylist(playlist);
    state = HiveService.instance.savedPlaylists;
  }
}
