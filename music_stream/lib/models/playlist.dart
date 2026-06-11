import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';
import 'track.dart';

class Playlist extends Equatable {
  const Playlist({
    required this.id,
    required this.title,
    this.description = '',
    this.artwork = '',
    this.curator = 'Aura',
    this.tracks = const [],
  });

  final String id;
  final String title;
  final String description;
  final String artwork;
  final String curator;
  final List<Track> tracks;

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: JsonUtils.str(json['id'] ?? json['_id']),
      title: JsonUtils.str(json['title'] ?? json['name'], 'Playlist'),
      description: JsonUtils.str(json['description']),
      artwork: JsonUtils.pickImage(json),
      curator: JsonUtils.str(json['curator'], 'Aura'),
      tracks:
          JsonUtils.listOfMaps(json['tracks']).map(Track.fromJson).toList(),
    );
  }

  @override
  List<Object?> get props => [id, title, tracks];
}
