import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/search_results.dart';
import '../../providers/player_provider.dart';
import '../../providers/search_provider.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/loading_shimmer.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';

/// Search — debounced query, recent/trending suggestions, grouped results.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      ref.read(searchQueryProvider.notifier).state = value.trim();
    });
  }

  void _submit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    ref.read(recentSearchesProvider.notifier).add(q);
    ref.read(searchQueryProvider.notifier).state = q;
  }

  void _setQuery(String q) {
    _controller.text = q;
    _controller.selection =
        TextSelection.collapsed(offset: q.length);
    _submit(q);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);

    return AuraBackground(
      topColor: AppColors.secondary,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text('Search', style: AppTextStyles.headline)),
                ],
              ),
            ),
            _SearchField(
              controller: _controller,
              focusNode: _focus,
              onChanged: _onChanged,
              onSubmitted: _submit,
              onClear: () {
                _controller.clear();
                ref.read(searchQueryProvider.notifier).state = '';
              },
            ),
            Expanded(
              child: query.isEmpty
                  ? _SuggestionsView(onTapQuery: _setQuery)
                  : _ResultsView(query: query),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: AppTextStyles.body,
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Songs, artists, albums, podcasts',
          hintStyle: AppTextStyles.cardSubtitle,
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppColors.textSecondary),
          suffixIcon: ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, value, __) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textSecondary),
                    onPressed: onClear,
                  ),
          ),
          filled: true,
          fillColor: AppColors.surfaceVariant,
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _SuggestionsView extends ConsumerWidget {
  const _SuggestionsView({required this.onTapQuery});
  final ValueChanged<String> onTapQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSearchesProvider);
    final trending = ref.watch(trendingSearchesProvider);

    return ListView(
      padding: const EdgeInsets.only(bottom: 200),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(
                child: SectionHeader(title: 'Recent searches'),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: GestureDetector(
                  onTap: () =>
                      ref.read(recentSearchesProvider.notifier).clear(),
                  child: Text('Clear',
                      style: AppTextStyles.cardSubtitle
                          .copyWith(color: AppColors.tertiary)),
                ),
              ),
            ],
          ),
          ...recent.map((q) => ListTile(
                leading: const Icon(Icons.history_rounded,
                    color: AppColors.textSecondary),
                title: Text(q, style: AppTextStyles.body),
                trailing: const Icon(Icons.north_west_rounded,
                    size: 16, color: AppColors.textTertiary),
                onTap: () => onTapQuery(q),
              )),
        ],
        const SectionHeader(title: 'Trending now'),
        trending.maybeWhen(
          data: (items) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: items
                  .map((q) => ActionChip(
                        label: Text(q),
                        backgroundColor: AppColors.surfaceVariant,
                        labelStyle: AppTextStyles.cardSubtitle,
                        onPressed: () => onTapQuery(q),
                      ))
                  .toList(),
            ),
          ),
          orElse: () => const Padding(
            padding: EdgeInsets.all(20),
            child: ListShimmer(itemCount: 3),
          ),
        ),
      ],
    );
  }
}

class _ResultsView extends ConsumerWidget {
  const _ResultsView({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(searchResultsProvider);
    return async.when(
      loading: () => const ListShimmer(itemCount: 8),
      error: (e, _) => ErrorView(
        message: e.toString(),
        onRetry: () => ref.invalidate(searchResultsProvider),
      ),
      data: (results) {
        if (results.isEmpty) {
          return EmptyView(
            icon: Icons.search_off_rounded,
            message: 'No results for "$query"',
            subtitle: 'Try a different spelling or keyword.',
          );
        }
        return _GroupedResults(results: results);
      },
    );
  }
}

class _GroupedResults extends ConsumerWidget {
  const _GroupedResults({required this.results});
  final SearchResults results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 200),
      children: [
        if (results.artists.isNotEmpty) ...[
          const SectionHeader(title: 'Artists'),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: results.artists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, i) => ArtistCard(artist: results.artists[i]),
            ),
          ),
        ],
        if (results.tracks.isNotEmpty) ...[
          const SectionHeader(title: 'Songs'),
          // Play the tapped song, then queue other songs by the same artist
          // (rather than the unrelated other search results).
          ...results.tracks.map((t) => TrackTile(
                track: t,
                contextLabel: 'Search results',
                onTap: () =>
                    ref.read(playerProvider.notifier).playFromSearch(t),
                trailing: TrackTrailingActions(track: t),
              )),
        ],
        if (results.albums.isNotEmpty) ...[
          const SectionHeader(title: 'Albums'),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: results.albums.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, i) => AlbumCard(album: results.albums[i]),
            ),
          ),
        ],
        if (results.podcasts.isNotEmpty) ...[
          const SectionHeader(title: 'Podcasts'),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: results.podcasts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, i) => PodcastCard(podcast: results.podcasts[i]),
            ),
          ),
        ],
      ],
    );
  }
}
