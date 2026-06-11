import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/search_results.dart';
import '../services/storage/hive_service.dart';
import 'core_providers.dart';

/// Trending search terms (optional backend endpoint, falls back to a curated
/// local list so the UI always has something to show).
final trendingSearchesProvider = FutureProvider<List<String>>((ref) async {
  final remote = await ref.watch(searchRepositoryProvider).trendingSearches();
  if (remote.isNotEmpty) return remote;
  return const [
    'Lo-fi beats',
    'Phonk',
    'Top 50 Global',
    'Workout',
    'Chill vibes',
    'Synthwave',
    'Jazz classics',
    'Focus flow',
  ];
});

final recentSearchesProvider =
    StateNotifierProvider<RecentSearchesController, List<String>>(
        (ref) => RecentSearchesController());

class RecentSearchesController extends StateNotifier<List<String>> {
  RecentSearchesController() : super(HiveService.instance.recentSearches);

  Future<void> add(String query) async {
    await HiveService.instance.addRecentSearch(query);
    state = HiveService.instance.recentSearches;
  }

  Future<void> clear() async {
    await HiveService.instance.clearRecentSearches();
    state = const [];
  }
}

/// Current query string (debounced in the UI before being set here).
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Search results for the active query. Empty query → empty results.
final searchResultsProvider =
    FutureProvider.autoDispose<SearchResults>((ref) async {
  final query = ref.watch(searchQueryProvider).trim();
  if (query.isEmpty) return const SearchResults();

  // Keep the result around briefly to avoid flicker while typing.
  final link = ref.keepAlive();
  Timer(const Duration(seconds: 30), link.close);

  final repo = ref.watch(searchRepositoryProvider);
  final results = await repo.search(query);
  return results;
});
