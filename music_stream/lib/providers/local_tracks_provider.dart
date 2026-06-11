import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/track.dart';
import '../services/local_import_service.dart';
import '../services/storage/hive_service.dart';

final localImportServiceProvider =
    Provider<LocalImportService>((ref) => LocalImportService());

/// Imported on-device tracks, persisted locally in Hive.
final localTracksProvider =
    StateNotifierProvider<LocalTracksController, List<Track>>(
        (ref) => LocalTracksController(ref));

class LocalTracksController extends StateNotifier<List<Track>> {
  LocalTracksController(this._ref) : super(HiveService.instance.localTracks);

  final Ref _ref;

  void _refresh() => state = HiveService.instance.localTracks;

  /// Opens the picker and imports selected files. Returns how many were added.
  Future<int> import() async {
    final imported =
        await _ref.read(localImportServiceProvider).pickAndImport();
    _refresh();
    return imported.length;
  }

  /// Opens a folder picker and imports all audio files within. Returns the count.
  Future<int> importDirectory() async {
    final imported =
        await _ref.read(localImportServiceProvider).pickDirectoryAndImport();
    _refresh();
    return imported.length;
  }

  Future<void> remove(String id) async {
    await HiveService.instance.deleteLocalTrack(id);
    _refresh();
  }
}
