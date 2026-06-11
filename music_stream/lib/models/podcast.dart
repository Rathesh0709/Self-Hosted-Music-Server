import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';

/// A single podcast episode.
class Episode extends Equatable {
  const Episode({
    required this.id,
    required this.title,
    required this.podcastId,
    this.podcastName = '',
    this.description = '',
    this.artwork = '',
    this.duration = Duration.zero,
    this.publishedAt,
    this.streamUrl,
    this.infoHash,
    this.fileIdx,
  });

  final String id;
  final String title;
  final String podcastId;
  final String podcastName;
  final String description;
  final String artwork;
  final Duration duration;
  final DateTime? publishedAt;
  final String? streamUrl;
  final String? infoHash;
  final int? fileIdx;

  factory Episode.fromJson(Map<String, dynamic> json,
      {String podcastName = '', String artworkFallback = ''}) {
    final durMs = JsonUtils.intOrNull(json['durationMs']) ??
        ((JsonUtils.numOrNull(json['duration']) ?? 0) * 1000).round();
    final art = JsonUtils.pickImage(json);
    return Episode(
      id: JsonUtils.str(json['id'] ?? json['_id']),
      title: JsonUtils.str(json['title'] ?? json['name'], 'Episode'),
      podcastId: JsonUtils.str(json['podcastId']),
      podcastName: JsonUtils.str(json['podcastName'], podcastName),
      description: JsonUtils.stripHtml(json['description']),
      artwork: art.isEmpty ? artworkFallback : art,
      duration: Duration(milliseconds: durMs),
      publishedAt: DateTime.tryParse(JsonUtils.str(json['publishedAt'])),
      streamUrl: json['streamUrl']?.toString() ?? json['url']?.toString(),
      infoHash: json['infoHash']?.toString(),
      fileIdx: JsonUtils.intOrNull(json['fileIdx']),
    );
  }

  @override
  List<Object?> get props => [id, title, podcastId];
}

/// A podcast show with its episode list.
class Podcast extends Equatable {
  const Podcast({
    required this.id,
    required this.title,
    this.author = '',
    this.artwork = '',
    this.description = '',
    this.category = '',
    this.episodes = const [],
    this.episodeCount = 0,
  });

  final String id;
  final String title;
  final String author;
  final String artwork;
  final String description;
  final String category;
  final List<Episode> episodes;
  final int episodeCount;

  factory Podcast.fromJson(Map<String, dynamic> json) {
    final title = JsonUtils.str(json['title'] ?? json['name'], 'Podcast');
    final art = JsonUtils.pickImage(json);
    final eps = JsonUtils.listOfMaps(json['episodes'])
        .map((e) =>
            Episode.fromJson(e, podcastName: title, artworkFallback: art))
        .toList();
    return Podcast(
      id: JsonUtils.str(json['id'] ?? json['_id']),
      title: title,
      author: JsonUtils.str(json['author'] ?? json['artist']),
      artwork: art,
      description: JsonUtils.stripHtml(json['description']),
      category: JsonUtils.str(json['category']),
      episodes: eps,
      episodeCount: JsonUtils.intOrNull(json['episodeCount']) ?? eps.length,
    );
  }

  @override
  List<Object?> get props => [id, title];
}
