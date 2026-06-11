import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/album.dart';
import '../../models/track.dart';
import '../../providers/artist_provider.dart';
import '../../providers/download_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/podcast_provider.dart';
import '../../providers/recommendation_provider.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/horizontal_section.dart';
import '../../shared/widgets/loading_shimmer.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/section_header.dart';

/// Home — discovery feed with a greeting header and many lazy carousels.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuraBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceHigh,
          onRefresh: () async {
            ref.invalidate(popularAlbumsProvider);
            ref.invalidate(newReleasesProvider);
            ref.invalidate(trendingArtistsProvider);
            ref.invalidate(recommendedTracksProvider);
            ref.invalidate(hindiSongsProvider);
            ref.invalidate(englishSongsProvider);
            ref.invalidate(featuredPlaylistsProvider);
            ref.invalidate(becauseYouListenedProvider);
            ref.read(recentlyPlayedProvider.notifier).refresh();
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              const SliverToBoxAdapter(child: _HomeHeader()),
              const SliverToBoxAdapter(child: _YourPlaylistsSection()),
              const SliverToBoxAdapter(child: _QuickPicksGrid()),
              SliverToBoxAdapter(
                child: _RecentlyPlayedSection(),
              ),
              SliverToBoxAdapter(child: _FollowedPodcastsSection()),
              SliverToBoxAdapter(child: _BecauseYouListenedSection()),
              SliverToBoxAdapter(child: _ContinueListeningSection()),
              SliverToBoxAdapter(child: _AlbumFeed(
                title: 'Popular albums',
                provider: popularAlbumsProvider,
              )),
              SliverToBoxAdapter(child: _TrendingArtistsSection()),
              SliverToBoxAdapter(child: _LanguageSongsSection(
                title: 'Trending in Hindi',
                provider: hindiSongsProvider,
              )),
              SliverToBoxAdapter(child: _RecommendedSection()),
              SliverToBoxAdapter(child: _LanguageSongsSection(
                title: 'Popular in English',
                provider: englishSongsProvider,
              )),
              SliverToBoxAdapter(child: _AlbumFeed(
                title: 'New releases',
                provider: newReleasesProvider,
              )),
              SliverToBoxAdapter(child: _FeaturedPlaylistsSection()),
              SliverToBoxAdapter(child: _DownloadsTeaser()),
              const SliverToBoxAdapter(child: SizedBox(height: 180)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Formatters.greeting(),
                    style: AppTextStyles.cardSubtitle),
                const SizedBox(height: 2),
                Text('Aura Music', style: AppTextStyles.displayLarge),
              ],
            ),
          ),
          _RoundIcon(
            icon: Icons.download_rounded,
            onTap: () => context.push(AppRoutes.downloads),
          ),
          const SizedBox(width: 8),
          _RoundIcon(
            icon: Icons.settings_outlined,
            onTap: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0);
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}

/// 2-column "quick picks" of recently played, Spotify-style.
class _QuickPicksGrid extends ConsumerWidget {
  const _QuickPicksGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentlyPlayedProvider).take(6).toList();
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 60,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: recent.length,
        itemBuilder: (context, i) {
          final track = recent[i];
          return GestureDetector(
            onTap: () =>
                ref.read(playerProvider.notifier).playTracks(recent,
                    startIndex: i, context: 'Recently played'),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  NetworkArtwork(url: track.artwork, size: 60, radius: 0),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(track.title,
                        style: AppTextStyles.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          );
        },
      ),
    ).animate().fadeIn(delay: 100.ms);
  }
}

class _RecentlyPlayedSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentlyPlayedProvider);
    if (recent.isEmpty) return const SizedBox.shrink();
    return HorizontalSection(
      title: 'Recently played',
      itemCount: recent.length,
      itemBuilder: (context, i) =>
          _TrackArtCard(track: recent[i], queue: recent, index: i),
    );
  }
}

class _FollowedPodcastsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedPodcastSummariesProvider);
    if (followed.isEmpty) return const SizedBox.shrink();
    return HorizontalSection(
      title: 'Followed podcasts',
      onSeeAll: () => context.go(AppRoutes.podcasts),
      itemCount: followed.length,
      itemBuilder: (context, i) => PodcastCard(podcast: followed[i]),
    );
  }
}

class _BecauseYouListenedSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(becauseYouListenedProvider);
    return async.maybeWhen(
      data: (rec) {
        if (rec == null) return const SizedBox.shrink();
        return HorizontalSection(
          title: 'Because you listened to ${rec.seed.title}',
          itemCount: rec.tracks.length,
          itemBuilder: (context, i) => _TrackArtCard(
            track: rec.tracks[i],
            queue: rec.tracks,
            index: i,
            contextLabel: 'Because you listened to ${rec.seed.title}',
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _ContinueListeningSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Continue listening = recently played tracks that have downloads or are
    // long-form. For now we reuse recently played as a stand-in feed.
    final recent = ref.watch(recentlyPlayedProvider).reversed.take(8).toList();
    if (recent.isEmpty) return const SizedBox.shrink();
    return HorizontalSection(
      title: 'Continue listening',
      itemCount: recent.length,
      itemBuilder: (context, i) =>
          _TrackArtCard(track: recent[i], queue: recent, index: i),
    );
  }
}

/// Reusable square art card that plays a track within a queue.
class _TrackArtCard extends ConsumerWidget {
  const _TrackArtCard(
      {required this.track,
      required this.queue,
      required this.index,
      this.contextLabel = 'Home'});
  final Track track;
  final List<Track> queue;
  final int index;
  final String contextLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref
          .read(playerProvider.notifier)
          .playTracks(queue, startIndex: index, context: contextLabel),
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NetworkArtwork(url: track.artwork, size: 150, radius: 16),
            const SizedBox(height: 10),
            Text(track.title,
                style: AppTextStyles.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Text(track.artistName,
                style: AppTextStyles.cardSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// Generic album-feed carousel bound to a [FutureProvider].
class _AlbumFeed extends ConsumerWidget {
  const _AlbumFeed({required this.title, required this.provider});
  final String title;
  final FutureProvider<List<Album>> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [SectionHeader(title: title), const CarouselShimmer()],
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (albums) => HorizontalSection(
        title: title,
        itemCount: albums.length,
        itemBuilder: (context, i) => AlbumCard(album: albums[i]),
      ),
    );
  }
}

class _TrendingArtistsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trendingArtistsProvider);
    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          SectionHeader(title: 'Trending artists'),
          CarouselShimmer(),
        ],
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (artists) => HorizontalSection(
        title: 'Trending artists',
        height: 200,
        itemCount: artists.length,
        itemBuilder: (context, i) => ArtistCard(artist: artists[i]),
      ),
    );
  }
}

class _RecommendedSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recommendedTracksProvider);
    return async.maybeWhen(
      data: (tracks) => HorizontalSection(
        title: 'Recommended for you',
        itemCount: tracks.length,
        itemBuilder: (context, i) =>
            _TrackArtCard(track: tracks[i], queue: tracks, index: i),
      ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _FeaturedPlaylistsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(featuredPlaylistsProvider);
    return async.maybeWhen(
      data: (playlists) => HorizontalSection(
        title: 'Featured playlists',
        height: 230,
        itemExtent: 170,
        itemCount: playlists.length,
        itemBuilder: (context, i) => PlaylistCard(playlist: playlists[i]),
      ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// User-created playlists, pinned to the top of Home.
class _YourPlaylistsSection extends ConsumerWidget {
  const _YourPlaylistsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    if (playlists.isEmpty) return const SizedBox.shrink();
    return HorizontalSection(
      title: 'Your playlists',
      height: 210,
      itemExtent: 150,
      itemCount: playlists.length,
      itemBuilder: (context, i) {
        final pl = playlists[i];
        return GestureDetector(
          onTap: () => context.push(AppRoutes.playlist(pl.id)),
          child: SizedBox(
            width: 140,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NetworkArtwork(
                  url: pl.artwork,
                  size: 140,
                  radius: 16,
                  icon: Icons.queue_music_rounded,
                ),
                const SizedBox(height: 10),
                Text(pl.title,
                    style: AppTextStyles.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text('${pl.tracks.length} songs',
                    style: AppTextStyles.cardSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Generic track carousel bound to a [FutureProvider] (Hindi/English feeds).
class _LanguageSongsSection extends ConsumerWidget {
  const _LanguageSongsSection({required this.title, required this.provider});
  final String title;
  final FutureProvider<List<Track>> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    return async.maybeWhen(
      data: (tracks) {
        if (tracks.isEmpty) return const SizedBox.shrink();
        return HorizontalSection(
          title: title,
          itemCount: tracks.length,
          itemBuilder: (context, i) => _TrackArtCard(
            track: tracks[i],
            queue: tracks,
            index: i,
            contextLabel: title,
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _DownloadsTeaser extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadProvider).where((d) => d.isComplete).toList();
    if (downloads.isEmpty) return const SizedBox.shrink();
    return HorizontalSection(
      title: 'Downloads',
      onSeeAll: () => context.push(AppRoutes.downloads),
      itemCount: downloads.length,
      itemBuilder: (context, i) {
        final track = downloads[i].track;
        return _TrackArtCard(
          track: track,
          queue: downloads.map((d) => d.track).toList(),
          index: i,
        );
      },
    );
  }
}
