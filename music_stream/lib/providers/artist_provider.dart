import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/artist.dart';
import 'core_providers.dart';

/// Full artist detail by id (`GET /artist/:id`).
final artistProvider =
    FutureProvider.autoDispose.family<Artist, String>((ref, id) async {
  return ref.watch(artistRepositoryProvider).getArtist(id);
});

/// Trending artists for the Home carousel.
final trendingArtistsProvider = FutureProvider<List<Artist>>((ref) async {
  return ref.watch(artistRepositoryProvider).trendingArtists();
});
