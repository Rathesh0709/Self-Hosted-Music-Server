import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/artist.dart';
import '../../providers/artist_provider.dart';
import '../../providers/player_provider.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';

class ArtistScreen extends ConsumerWidget {
  const ArtistScreen({super.key, required this.artistId});
  final String artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(artistProvider(artistId));
    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      body: async.when(
        loading: () => const _ArtistLoading(),
        error: (e, _) => Center(
          child: ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(artistProvider(artistId)),
          ),
        ),
        data: (artist) => _ArtistBody(artist: artist),
      ),
    );
  }
}

class _ArtistLoading extends StatelessWidget {
  const _ArtistLoading();
  @override
  Widget build(BuildContext context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
}

class _ArtistBody extends ConsumerWidget {
  const _ArtistBody({required this.artist});
  final Artist artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannerUrl = artist.banner.isNotEmpty ? artist.banner : artist.image;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          expandedHeight: 340,
          pinned: true,
          backgroundColor: AppColors.background,
          leading: const _BackButton(),
          flexibleSpace: FlexibleSpaceBar(
            background: Hero(
              tag: 'artist-${artist.id}',
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (bannerUrl.isNotEmpty)
                    CachedNetworkImage(imageUrl: bannerUrl, fit: BoxFit.cover)
                  else
                    const ColoredBox(color: AppColors.surfaceHigh),
                  DecoratedBox(
                    decoration:
                        BoxDecoration(gradient: AppColors.scrim()),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(artist.name,
                            style: AppTextStyles.displayLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        if (artist.monthlyListeners != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${Formatters.compactNumber(artist.monthlyListeners)} monthly listeners',
                            style: AppTextStyles.cardSubtitle,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(child: _ActionBar(artist: artist)),
        if (artist.popularTracks.isNotEmpty) ...[
          const _Header('Popular'),
          SliverList.builder(
            itemCount: artist.popularTracks.length.clamp(0, 8),
            itemBuilder: (context, i) => TrackTile(
              track: artist.popularTracks[i],
              queue: artist.popularTracks,
              index: i,
              showIndex: true,
              showArtwork: false,
              trailing: TrackTrailingActions(track: artist.popularTracks[i]),
            ),
          ),
        ],
        if (artist.albums.isNotEmpty)
          SliverToBoxAdapter(
            child: _CarouselSection(
              title: 'Albums',
              children: artist.albums.map((a) => AlbumCard(album: a)).toList(),
            ),
          ),
        if (artist.singles.isNotEmpty)
          SliverToBoxAdapter(
            child: _CarouselSection(
              title: 'Singles & EPs',
              children:
                  artist.singles.map((a) => AlbumCard(album: a)).toList(),
            ),
          ),
        if (artist.similarArtists.isNotEmpty)
          SliverToBoxAdapter(
            child: _CarouselSection(
              title: 'Fans also like',
              height: 200,
              children: artist.similarArtists
                  .map((a) => ArtistCard(artist: a))
                  .toList(),
            ),
          ),
        if (artist.bio.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About', style: AppTextStyles.sectionTitle),
                  const SizedBox(height: 8),
                  Text(artist.bio,
                      style: AppTextStyles.cardSubtitle
                          .copyWith(height: 1.5)),
                ],
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 180)),
      ],
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.artist});
  final Artist artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPlay = artist.popularTracks.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.textTertiary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('Follow'),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: canPlay
                ? () async {
                    final controller = ref.read(playerProvider.notifier);
                    await controller.playTracks(artist.popularTracks, context: artist.name);
                    await controller.toggleShuffle();
                  }
                : null,
            icon: const Icon(Icons.shuffle_rounded),
            color: AppColors.textSecondary,
          ),
          const Spacer(),
          GestureDetector(
            onTap: canPlay
                ? () => ref
                    .read(playerProvider.notifier)
                    .playTracks(artist.popularTracks, context: artist.name)
                : null,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 34),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text(title, style: AppTextStyles.sectionTitle),
        ),
      );
}

class _CarouselSection extends StatelessWidget {
  const _CarouselSection(
      {required this.title, required this.children, this.height = 215});
  final String title;
  final List<Widget> children;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Text(title, style: AppTextStyles.sectionTitle),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: children.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (_, i) => children[i],
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: CircleAvatar(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}
