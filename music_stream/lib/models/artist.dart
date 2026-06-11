import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';
import 'album.dart';
import 'track.dart';

class Artist extends Equatable {
  const Artist({
    required this.id,
    required this.name,
    this.image = '',
    this.banner = '',
    this.monthlyListeners,
    this.bio = '',
    this.popularTracks = const [],
    this.albums = const [],
    this.singles = const [],
    this.similarArtists = const [],
  });

  final String id;
  final String name;
  final String image;
  final String banner;
  final num? monthlyListeners;
  final String bio;
  final List<Track> popularTracks;
  final List<Album> albums;
  final List<Album> singles;
  final List<Artist> similarArtists;

  factory Artist.fromJson(Map<String, dynamic> json) {
    final allAlbums =
        JsonUtils.listOfMaps(json['albums']).map(Album.fromJson).toList();
    return Artist(
      id: JsonUtils.str(json['id'] ?? json['_id']),
      name: JsonUtils.str(json['name'] ?? json['title'], 'Unknown Artist'),
      image: JsonUtils.pickImage(json),
      banner: JsonUtils.str(json['banner'] ?? json['cover']),
      monthlyListeners: JsonUtils.numOrNull(json['monthlyListeners']),
      bio: JsonUtils.str(json['bio'] ?? json['description']),
      popularTracks: JsonUtils.listOfMaps(json['popularTracks'] ?? json['tracks'])
          .map(Track.fromJson)
          .toList(),
      albums: allAlbums.where((a) => !a.isSingle).toList(),
      singles: [
        ...allAlbums.where((a) => a.isSingle),
        ...JsonUtils.listOfMaps(json['singles']).map(Album.fromJson),
      ],
      similarArtists: JsonUtils.listOfMaps(json['similarArtists'])
          .map(Artist.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, name];
}
