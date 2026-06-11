import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/podcast.dart';
import '../services/storage/hive_service.dart';
import 'core_providers.dart';

final podcastHomeProvider = FutureProvider<List<Podcast>>(
    (ref) => ref.watch(podcastRepositoryProvider).home());

final podcastDetailProvider =
    FutureProvider.autoDispose.family<Podcast, String>((ref, id) async {
  return ref.watch(podcastRepositoryProvider).getPodcast(id);
});

final podcastSearchProvider = FutureProvider.autoDispose
    .family<List<Podcast>, String>((ref, query) async {
  if (query.trim().isEmpty) return const [];
  return ref.watch(podcastRepositoryProvider).search(query);
});

/// Followed-podcast ids (persisted in Hive).
final followedPodcastsProvider =
    StateNotifierProvider<FollowedPodcastsController, Set<String>>(
        (ref) => FollowedPodcastsController());

class FollowedPodcastsController extends StateNotifier<Set<String>> {
  FollowedPodcastsController()
      : super(HiveService.instance.followedPodcastsBox.keys
            .map((e) => e.toString())
            .toSet());

  bool isFollowing(String id) => state.contains(id);

  Future<void> toggle(Podcast podcast) async {
    await HiveService.instance.toggleFollow(podcast.id, {
      'id': podcast.id,
      'title': podcast.title,
      'image': podcast.artwork,
      'author': podcast.author,
    });
    state = HiveService.instance.followedPodcastsBox.keys
        .map((e) => e.toString())
        .toSet();
  }
}

/// Followed podcasts as lightweight [Podcast] summaries (id/title/artwork/
/// author) read from the Hive follow store — for the home + podcasts sections.
final followedPodcastSummariesProvider = Provider<List<Podcast>>((ref) {
  ref.watch(followedPodcastsProvider); // rebuild when follows change
  final box = HiveService.instance.followedPodcastsBox;
  return box.keys.map((k) {
    final raw = box.get(k);
    final map = raw is String
        ? jsonDecode(raw) as Map<String, dynamic>
        : Map<String, dynamic>.from(raw as Map);
    return Podcast(
      id: map['id']?.toString() ?? k.toString(),
      title: map['title']?.toString() ?? 'Podcast',
      artwork: map['image']?.toString() ?? '',
      author: map['author']?.toString() ?? '',
    );
  }).toList();
});

/// Per-session playback speed for podcast playback.
final podcastSpeedProvider = StateProvider<double>((ref) => 1.0);

/// Sleep-timer remaining duration (null = off).
final sleepTimerProvider =
    StateNotifierProvider<SleepTimerController, Duration?>(
        (ref) => SleepTimerController());

class SleepTimerController extends StateNotifier<Duration?> {
  SleepTimerController() : super(null);

  void set(Duration? d) => state = d;
  void cancel() => state = null;
}
