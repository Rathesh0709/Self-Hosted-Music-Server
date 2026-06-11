import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';

/// A single playable music track returned by the backend.
///
/// [infoHash] + [fileIdx] map to the streaming endpoint:
///   GET /stream/:infoHash/:fileIdx
class Track extends Equatable {
  const Track({
    required this.id,
    required this.title,
    required this.artistName,
    this.artistId = '',
    this.albumName = '',
    this.albumId = '',
    this.artwork = '',
    this.duration = Duration.zero,
    this.trackNumber = 0,
    this.infoHash,
    this.fileIdx,
    this.streamUrl,
    this.isPodcast = false,
    this.playCount,
    this.source = '',
  });

  final String id;
  final String title;
  final String artistName;
  final String artistId;
  final String albumName;
  final String albumId;
  final String artwork;
  final Duration duration;
  final int trackNumber;

  /// Torrent stream coordinates (preferred when present).
  final String? infoHash;
  final int? fileIdx;

  /// Direct stream URL (overrides infoHash/fileIdx when supplied).
  final String? streamUrl;

  final bool isPodcast;
  final num? playCount;

  /// Audio source tag: 'jiosaavn' | 'youtube' | 'cache' (for the source badge).
  final String source;

  factory Track.fromJson(Map<String, dynamic> json) {
    final durMs = JsonUtils.intOrNull(json['durationMs']) ??
        ((JsonUtils.numOrNull(json['duration']) ?? 0) * 1000).round();
    return Track(
      id: JsonUtils.str(json['id'] ?? json['_id'] ?? json['infoHash']),
      title: JsonUtils.str(json['title'] ?? json['name'], 'Unknown'),
      artistName:
          JsonUtils.str(json['artist'] ?? json['artistName'], 'Unknown Artist'),
      artistId: JsonUtils.str(json['artistId']),
      albumName: JsonUtils.str(json['album'] ?? json['albumName']),
      albumId: JsonUtils.str(json['albumId']),
      artwork: JsonUtils.pickImage(json),
      duration: Duration(milliseconds: durMs),
      trackNumber: JsonUtils.intVal(json['trackNumber'] ?? json['track']),
      infoHash: json['infoHash']?.toString(),
      fileIdx: JsonUtils.intOrNull(json['fileIdx']),
      streamUrl: json['streamUrl']?.toString() ?? json['url']?.toString(),
      isPodcast: JsonUtils.boolVal(json['isPodcast']),
      playCount: JsonUtils.numOrNull(json['playCount']),
      source: JsonUtils.str(json['source']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artistName,
        'artistId': artistId,
        'album': albumName,
        'albumId': albumId,
        'image': artwork,
        'durationMs': duration.inMilliseconds,
        'trackNumber': trackNumber,
        'infoHash': infoHash,
        'fileIdx': fileIdx,
        'streamUrl': streamUrl,
        'isPodcast': isPodcast,
        'playCount': playCount,
        'source': source,
      };

  Track copyWith({String? streamUrl, String? artwork, Duration? duration}) =>
      Track(
        id: id,
        title: title,
        artistName: artistName,
        artistId: artistId,
        albumName: albumName,
        albumId: albumId,
        artwork: artwork ?? this.artwork,
        duration: duration ?? this.duration,
        trackNumber: trackNumber,
        infoHash: infoHash,
        fileIdx: fileIdx,
        streamUrl: streamUrl ?? this.streamUrl,
        isPodcast: isPodcast,
        playCount: playCount,
        source: source,
      );

  @override
  List<Object?> get props => [id, infoHash, fileIdx, streamUrl];
}
