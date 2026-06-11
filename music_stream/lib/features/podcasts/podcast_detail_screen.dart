import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/podcast.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import '../../providers/podcast_provider.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/resume_progress.dart';
import '../../shared/widgets/state_views.dart';
import 'episode_detail_screen.dart';
import 'widgets/podcast_controls_sheet.dart';

class PodcastDetailScreen extends ConsumerWidget {
  const PodcastDetailScreen({super.key, required this.podcastId});
  final String podcastId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(podcastDetailProvider(podcastId));
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const MiniPlayer(),
      body: async.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(podcastDetailProvider(podcastId)),
          ),
        ),
        data: (podcast) => _Body(podcast: podcast),
      ),
    );
  }
}

/// Converts an [Episode] to a playable [Track] for the shared audio engine.
Track _episodeToTrack(Episode e, Podcast p) => Track(
      id: e.id,
      title: e.title,
      artistName: e.podcastName.isEmpty ? p.title : e.podcastName,
      albumName: p.title,
      artwork: e.artwork.isEmpty ? p.artwork : e.artwork,
      duration: e.duration,
      streamUrl: e.streamUrl,
      infoHash: e.infoHash,
      fileIdx: e.fileIdx,
      isPodcast: true,
    );

class _Body extends ConsumerWidget {
  const _Body({required this.podcast});
  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedPodcastsProvider);
    final isFollowing = followed.contains(podcast.id);
    final episodes = podcast.episodes;
    final tracks = episodes.map((e) => _episodeToTrack(e, podcast)).toList();

    return AuraBackground(
      topColor: AppColors.tertiary,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: Colors.transparent,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.4),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.timer_outlined),
                onPressed: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const PodcastControlsSheet(),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                children: [
                  Hero(
                    tag: 'podcast-${podcast.id}',
                    child: NetworkArtwork(
                      url: podcast.artwork,
                      size: 180,
                      radius: 20,
                      icon: Icons.podcasts_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(podcast.title,
                      style: AppTextStyles.headline,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(podcast.author,
                      style: AppTextStyles.cardSubtitle
                          .copyWith(color: AppColors.primary)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: () => ref
                            .read(followedPodcastsProvider.notifier)
                            .toggle(podcast),
                        icon: Icon(isFollowing
                            ? Icons.check_rounded
                            : Icons.add_rounded),
                        label: Text(isFollowing ? 'Following' : 'Follow'),
                        style: FilledButton.styleFrom(
                          backgroundColor: isFollowing
                              ? AppColors.surfaceHigh
                              : AppColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filledTonal(
                        onPressed: tracks.isEmpty
                            ? null
                            : () => ref
                                .read(playerProvider.notifier)
                                .playTracks(tracks, context: podcast.title),
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ],
                  ),
                  if (podcast.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(podcast.description,
                        style: AppTextStyles.cardSubtitle
                            .copyWith(height: 1.5),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('${episodes.length} episodes',
                  style: AppTextStyles.sectionTitle),
            ),
          ),
          if (episodes.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyView(
                icon: Icons.podcasts_rounded,
                message: 'No episodes available',
              ),
            )
          else
            SliverList.builder(
              itemCount: episodes.length,
              itemBuilder: (context, i) => _EpisodeTile(
                episode: episodes[i],
                onPlay: () => ref
                    .read(playerProvider.notifier)
                    .playTracks(tracks, startIndex: i, context: podcast.title),
                onOpen: () => context.push(
                  AppRoutes.episode,
                  extra: EpisodeArgs(
                    episode: episodes[i],
                    podcast: podcast,
                    track: tracks[i],
                  ),
                ),
                track: tracks[i],
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 180)),
        ],
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.episode,
    required this.onPlay,
    required this.onOpen,
    required this.track,
  });

  final Episode episode;
  final VoidCallback onPlay;

  /// Opens the full episode player (with details). Tapping the row triggers it.
  final VoidCallback onOpen;
  final Track track;

  @override
  Widget build(BuildContext context) {
    final date = episode.publishedAt;
    final meta = [
      if (date != null)
        '${date.day}/${date.month}/${date.year}',
      if (episode.duration != Duration.zero)
        Formatters.duration(episode.duration),
    ].join(' • ');

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (meta.isNotEmpty)
              Text(meta, style: AppTextStyles.caption),
            const SizedBox(height: 4),
            Text(episode.title, style: AppTextStyles.cardTitle, maxLines: 2),
            if (episode.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(episode.description,
                  style: AppTextStyles.cardSubtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                GestureDetector(
                  onTap: onPlay,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.textTertiary),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.play_arrow_rounded,
                            size: 18, color: AppColors.textPrimary),
                        SizedBox(width: 4),
                        Text('Play'),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textTertiary),
              ],
            ),
            const SizedBox(height: 10),
            ResumeProgress(
                trackId: track.id, total: episode.duration, showLabel: true),
            const Divider(height: 28),
          ],
        ),
      ),
    );
  }
}
