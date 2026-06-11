import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../models/track.dart';
import 'storage/hive_service.dart';

/// Imports audio files from the device. Files are referenced in place (their
/// path is stored); the audio handler plays them via `streamUrl = file://...`.
class LocalImportService {
  static const _audioExtensions = {
    '.mp3', '.m4a', '.aac', '.flac', '.wav', '.ogg', '.opus', '.wma', '.aiff',
  };

  /// Opens the system file picker, persists a [Track] per chosen audio file,
  /// and returns the newly-imported tracks.
  Future<List<Track>> pickAndImport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      withData: false,
    );
    if (result == null) return const [];

    final imported = <Track>[];
    for (final file in result.files) {
      final path = file.path;
      if (path == null) continue;
      final track = _trackFromPath(path, file.name);
      await HiveService.instance.putLocalTrack(track);
      imported.add(track);
    }
    return imported;
  }

  /// Opens a folder picker and imports every audio file found within it
  /// (recursively). Returns the newly-imported tracks.
  Future<List<Track>> pickDirectoryAndImport() async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return const [];

    final imported = <Track>[];
    final root = Directory(dir);
    if (!root.existsSync()) return const [];

    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final ext = p.extension(entity.path).toLowerCase();
      if (!_audioExtensions.contains(ext)) continue;
      final track = _trackFromPath(entity.path, p.basename(entity.path));
      await HiveService.instance.putLocalTrack(track);
      imported.add(track);
    }
    return imported;
  }

  Track _trackFromPath(String path, String fileName) {
    final base = p.basenameWithoutExtension(fileName);
    // Stable id from the path so re-importing the same file updates in place.
    final id = 'local_${path.hashCode.toUnsigned(32).toRadixString(16)}';

    String title = base;
    String artist = 'Local file';
    // Common "Artist - Title" filename convention.
    final dash = base.indexOf(' - ');
    if (dash > 0) {
      artist = base.substring(0, dash).trim();
      title = base.substring(dash + 3).trim();
    }

    return Track(
      id: id,
      title: title.isEmpty ? fileName : title,
      artistName: artist,
      streamUrl: Uri.file(path).toString(),
    );
  }
}
