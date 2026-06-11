import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/album.dart';
import '../../providers/download_provider.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';
import '../../providers/album_provider.dart';

class AlbumScreen extends ConsumerWidget {
  const AlbumScreen({super.key, required this.albumId});
  final String albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(albumProvider(albumId));
    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      body: async.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(albumProvider(albumId)),
          ),
        ),
        data: (album) => _AlbumBody(album: album),
      ),
    );
  }
}

class _AlbumBody extends ConsumerWidget {
  const _AlbumBody({required this.album});
  final Album album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          expandedHeight: 380,
          pinned: true,
          backgroundColor: AppColors.background,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: CircleAvatar(
              backgroundColor: Colors.black.withValues(alpha: 0.4),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.5),
                        AppColors.background,
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 40, top: 40),
                    child: Hero(
                      tag: 'album-${album.id}',
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: NetworkArtwork(
                            url: album.artwork, size: 220, radius: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _AlbumInfo(album: album)),
        SliverToBoxAdapter(child: _AlbumActions(album: album)),
        SliverList.builder(
          itemCount: album.tracks.length,
          itemBuilder: (context, i) => TrackTile(
            track: album.tracks[i],
            queue: album.tracks,
            index: i,
            showIndex: true,
            showArtwork: false,
            trailing: TrackTrailingActions(track: album.tracks[i]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 180)),
      ],
    );
  }
}

class _AlbumInfo extends StatelessWidget {
  const _AlbumInfo({required this.album});
  final Album album;

  @override
  Widget build(BuildContext context) {
    final meta = [
      album.type == 'single' ? 'Single' : 'Album',
      if (album.year != null) '${album.year}',
      '${album.trackCount} tracks',
      if (album.totalDuration != Duration.zero)
        Formatters.duration(album.totalDuration),
    ].join(' • ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(album.title, style: AppTextStyles.headline),
          const SizedBox(height: 6),
          Text(album.artistName,
              style: AppTextStyles.body.copyWith(color: AppColors.primary)),
          const SizedBox(height: 4),
          Text(meta, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _AlbumActions extends ConsumerWidget {
  const _AlbumActions({required this.album});
  final Album album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerProvider.notifier);
    final isSaved =
        ref.watch(savedAlbumsProvider).any((a) => a.id == album.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: () {
              ref.read(savedAlbumsProvider.notifier).toggle(album);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                    content: Text(isSaved
                        ? 'Removed "${album.title}" from library'
                        : 'Saved "${album.title}" to library')));
            },
            icon: Icon(isSaved
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded),
            label: Text(isSaved ? 'Saved' : 'Save album'),
            style: OutlinedButton.styleFrom(
              foregroundColor:
                  isSaved ? AppColors.primary : AppColors.textPrimary,
              side: BorderSide(
                  color:
                      isSaved ? AppColors.primary : AppColors.textTertiary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              ref.read(downloadProvider.notifier).downloadAll(album.tracks);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                    content:
                        Text('Downloading "${album.title}"')));
            },
            icon: const Icon(Icons.download_rounded),
            color: AppColors.textSecondary,
            tooltip: 'Download album',
          ),
          IconButton(
            onPressed: () async {
              await controller.playTracks(album.tracks, context: album.title);
              await controller.toggleShuffle();
            },
            icon: const Icon(Icons.shuffle_rounded),
            color: AppColors.textSecondary,
          ),
          const Spacer(),
          GestureDetector(
            onTap: album.tracks.isEmpty
                ? null
                : () => controller.playTracks(album.tracks, context: album.title),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.play_arrow_rounded, color: Colors.white),
                  SizedBox(width: 6),
                  Text('Play',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
