import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/album.dart';
import '../../models/artist.dart';
import '../../models/playlist.dart';
import '../../models/podcast.dart';
import '../../router/app_routes.dart';
import 'network_artwork.dart';

/// Vertical album / playlist card used in horizontal carousels.
class AlbumCard extends StatelessWidget {
  const AlbumCard({super.key, required this.album, this.width = 150});

  final Album album;
  final double width;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.album(album.id)),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'album-${album.id}',
              child: NetworkArtwork(
                  url: album.artwork, size: width, radius: 16),
            ),
            const SizedBox(height: 10),
            Text(album.title,
                style: AppTextStyles.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(
              album.isSingle ? 'Single • ${album.artistName}' : album.artistName,
              style: AppTextStyles.cardSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular artist card.
class ArtistCard extends StatelessWidget {
  const ArtistCard({super.key, required this.artist, this.size = 140});

  final Artist artist;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.artist(artist.id)),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        child: Column(
          children: [
            Hero(
              tag: 'artist-${artist.id}',
              child: NetworkArtwork(
                url: artist.image,
                size: size,
                circle: true,
                icon: Icons.person_rounded,
              ),
            ),
            const SizedBox(height: 10),
            Text(artist.name,
                style: AppTextStyles.cardTitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            if (artist.monthlyListeners != null)
              Text(
                '${Formatters.compactNumber(artist.monthlyListeners)} listeners',
                style: AppTextStyles.caption,
                maxLines: 1,
              ),
          ],
        ),
      ),
    );
  }
}

/// Podcast show card.
class PodcastCard extends StatelessWidget {
  const PodcastCard({super.key, required this.podcast, this.width = 150});

  final Podcast podcast;
  final double width;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.podcast(podcast.id)),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'podcast-${podcast.id}',
              child: NetworkArtwork(
                url: podcast.artwork,
                size: width,
                radius: 16,
                icon: Icons.podcasts_rounded,
              ),
            ),
            const SizedBox(height: 10),
            Text(podcast.title,
                style: AppTextStyles.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(podcast.author.isEmpty ? 'Podcast' : podcast.author,
                style: AppTextStyles.cardSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// Featured playlist card with a gradient overlay title.
class PlaylistCard extends StatelessWidget {
  const PlaylistCard({super.key, required this.playlist, this.width = 170});

  final Playlist playlist;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            NetworkArtwork(
                url: playlist.artwork, size: width, radius: 16),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(playlist.title,
                      style: AppTextStyles.cardTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  Text(playlist.curator, style: AppTextStyles.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
