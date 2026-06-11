import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';
import 'track.dart';

class Album extends Equatable {
  const Album({
    required this.id,
    required this.title,
    required this.artistName,
    this.artistId = '',
    this.artwork = '',
    this.year,
    this.tracks = const [],
    this.trackCount = 0,
    this.type = 'album',
  });

  final String id;
  final String title;
  final String artistName;
  final String artistId;
  final String artwork;
  final int? year;
  final List<Track> tracks;
  final int trackCount;

  /// 'album' | 'single' | 'ep'
  final String type;

  bool get isSingle => type == 'single' || trackCount == 1;

  Duration get totalDuration => tracks.fold(
        Duration.zero,
        (sum, t) => sum + t.duration,
      );

  factory Album.fromJson(Map<String, dynamic> json) {
    final tracks =
        JsonUtils.listOfMaps(json['tracks']).map(Track.fromJson).toList();
    return Album(
      id: JsonUtils.str(json['id'] ?? json['_id']),
      title: JsonUtils.str(json['title'] ?? json['name'], 'Unknown Album'),
      artistName:
          JsonUtils.str(json['artist'] ?? json['artistName'], 'Unknown Artist'),
      artistId: JsonUtils.str(json['artistId']),
      artwork: JsonUtils.pickImage(json),
      year: JsonUtils.intOrNull(json['year'] ?? json['releaseYear']),
      tracks: tracks,
      trackCount: JsonUtils.intOrNull(json['trackCount']) ?? tracks.length,
      type: JsonUtils.str(json['type'], 'album').toLowerCase(),
    );
  }

  @override
  List<Object?> get props => [id, title, artistName];
}
