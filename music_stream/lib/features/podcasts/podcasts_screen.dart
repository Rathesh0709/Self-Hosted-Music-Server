import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/podcast.dart';
import '../../providers/podcast_provider.dart';
import '../../providers/recommendation_provider.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/horizontal_section.dart';
import '../../shared/widgets/loading_shimmer.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';

/// Dedicated podcast experience: home feed + inline search.
class PodcastsScreen extends ConsumerStatefulWidget {
  const PodcastsScreen({super.key});

  @override
  ConsumerState<PodcastsScreen> createState() => _PodcastsScreenState();
}

class _PodcastsScreenState extends ConsumerState<PodcastsScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450),
        () => setState(() => _query = value.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AuraBackground(
      topColor: AppColors.tertiary,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                      child: Text('Podcasts', style: AppTextStyles.headline)),
                  const Icon(Icons.podcasts_rounded,
                      color: AppColors.tertiary),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _controller,
                onChanged: _onChanged,
                style: AppTextStyles.body,
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'Search podcasts',
                  hintStyle: AppTextStyles.cardSubtitle,
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? const _PodcastHomeFeed()
                  : _PodcastSearchResults(query: _query),
            ),
          ],
        ),
      ),
    );
  }
}

class _PodcastHomeFeed extends ConsumerWidget {
  const _PodcastHomeFeed();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(podcastHomeProvider);
    final followed = ref.watch(followedPodcastSummariesProvider);
    final continueEps = ref
        .watch(recentlyPlayedProvider)
        .where((t) => t.isPodcast)
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 200),
      children: [
        if (followed.isNotEmpty)
          HorizontalSection(
            title: 'Followed podcasts',
            itemCount: followed.length,
            itemBuilder: (context, i) => PodcastCard(podcast: followed[i]),
          ),
        if (continueEps.isNotEmpty)
          HorizontalSection(
            title: 'Continue listening',
            itemCount: continueEps.length,
            itemBuilder: (context, i) => SizedBox(
              width: 260,
              child: TrackTile(
                track: continueEps[i],
                queue: continueEps,
                index: i,
              ),
            ),
          ),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: 20),
            child: CarouselShimmer(),
          ),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(podcastHomeProvider),
          ),
          data: (podcasts) {
            if (podcasts.isEmpty) {
              return const EmptyView(
                icon: Icons.podcasts_rounded,
                message: 'No podcasts yet',
                subtitle: 'Connect your backend to populate this feed.',
              );
            }
            return Column(
              children: [
                HorizontalSection(
                  title: 'Podcasts for you',
                  itemCount: podcasts.length,
                  itemBuilder: (context, i) =>
                      PodcastCard(podcast: podcasts[i]),
                ),
                const SectionHeader(title: 'Browse all'),
                ...podcasts.map((p) => _PodcastListTile(podcast: p)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PodcastSearchResults extends ConsumerWidget {
  const _PodcastSearchResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(podcastSearchProvider(query));
    return async.when(
      loading: () => const ListShimmer(),
      error: (e, _) => ErrorView(message: e.toString()),
      data: (podcasts) {
        if (podcasts.isEmpty) {
          return EmptyView(
            icon: Icons.search_off_rounded,
            message: 'No podcasts for "$query"',
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 200),
          children: podcasts.map((p) => _PodcastListTile(podcast: p)).toList(),
        );
      },
    );
  }
}

/// Shared list row for a podcast show (used in feed + search).
class _PodcastListTile extends StatelessWidget {
  const _PodcastListTile({required this.podcast});
  final Podcast podcast;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      onTap: () => context.push(AppRoutes.podcast(podcast.id)),
      leading: NetworkArtwork(
        url: podcast.artwork,
        size: 56,
        radius: 10,
        icon: Icons.podcasts_rounded,
      ),
      title: Text(podcast.title,
          style: AppTextStyles.cardTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
      subtitle: Text(
        podcast.author.isEmpty ? 'Podcast' : podcast.author,
        style: AppTextStyles.caption,
      ),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.textTertiary),
    );
  }
}
