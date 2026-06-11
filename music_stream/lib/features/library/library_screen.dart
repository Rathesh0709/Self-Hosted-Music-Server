import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/track.dart';
import '../../providers/download_provider.dart';
import '../../providers/library_provider.dart';
import '../../shared/widgets/cards.dart';
import '../../providers/local_tracks_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/podcast_provider.dart';
import '../../providers/recommendation_provider.dart';
import '../playlists/import/playlist_import_sheet.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';

/// Your Library — favorites, downloads, recently played, playlists, podcasts.
///
/// Uses a plain Column + TabBar (no NestedScrollView pinned sliver, which had
/// an invalid-geometry crash) for a stable layout.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final downloads =
        ref.watch(downloadProvider).where((d) => d.isComplete).toList();
    final recent = ref.watch(recentlyPlayedProvider);
    final followed = ref.watch(followedPodcastsProvider);

    return AuraBackground(
      child: SafeArea(
        bottom: false,
        child: DefaultTabController(
          length: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Your Library',
                          style: AppTextStyles.headline),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_box_outlined),
                      color: AppColors.textPrimary,
                      tooltip: 'Import songs',
                      onPressed: () => _importLocal(context, ref),
                    ),
                  ],
                ),
              ),
              _QuickTiles(
                favCount: favorites.length,
                downloadCount: downloads.length,
              ),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.textPrimary,
                unselectedLabelColor: AppColors.textTertiary,
                tabs: [
                  Tab(text: 'Playlists'),
                  Tab(text: 'Favorites'),
                  Tab(text: 'Local'),
                  Tab(text: 'Downloads'),
                  Tab(text: 'Recent'),
                  Tab(text: 'Podcasts'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    const _PlaylistsTab(),
                    const _FavoritesTab(),
                    const _LocalTab(),
                    _TrackList(
                      tracks: downloads.map((d) => d.track).toList(),
                      emptyMessage: 'No downloads yet',
                      emptyIcon: Icons.download_done_rounded,
                    ),
                    _TrackList(
                      tracks: recent,
                      emptyMessage: 'Nothing played yet',
                      emptyIcon: Icons.history_rounded,
                    ),
                    _FollowedPodcasts(ids: followed.toList()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _importLocal(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<_ImportChoice>(
      context: context,
      backgroundColor: AppColors.surfaceHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.audio_file_rounded,
                  color: AppColors.primary),
              title: Text('Select songs', style: AppTextStyles.cardTitle),
              subtitle: Text('Pick one or more audio files',
                  style: AppTextStyles.caption),
              onTap: () => Navigator.pop(ctx, _ImportChoice.files),
            ),
            ListTile(
              leading: const Icon(Icons.folder_rounded,
                  color: AppColors.primary),
              title: Text('Select folder', style: AppTextStyles.cardTitle),
              subtitle: Text('Import all audio in a folder',
                  style: AppTextStyles.caption),
              onTap: () => Navigator.pop(ctx, _ImportChoice.folder),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(localTracksProvider.notifier);
    final count = choice == _ImportChoice.folder
        ? await notifier.importDirectory()
        : await notifier.import();
    messenger.showSnackBar(
      SnackBar(
        content: Text(count > 0
            ? 'Imported $count song${count == 1 ? '' : 's'}'
            : 'No songs imported'),
      ),
    );
  }
}

enum _ImportChoice { files, folder }

class _QuickTiles extends StatelessWidget {
  const _QuickTiles({required this.favCount, required this.downloadCount});

  final int favCount;
  final int downloadCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: _Tile(
              icon: Icons.favorite_rounded,
              label: 'Liked',
              count: favCount,
              gradient: AppColors.auraGradient,
              onTap: () => DefaultTabController.of(context).animateTo(1),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Tile(
              icon: Icons.download_rounded,
              label: 'Downloads',
              count: downloadCount,
              gradient: AppColors.primaryGradient,
              onTap: () => context.push(AppRoutes.downloads),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.count,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 72,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label,
                    style: AppTextStyles.cardTitle
                        .copyWith(color: Colors.white)),
                Text('$count',
                    style: AppTextStyles.caption
                        .copyWith(color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Playlists tab: user playlists + create/import buttons.
class _PlaylistsTab extends ConsumerWidget {
  const _PlaylistsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 200),
      children: [
        ListTile(
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.add_rounded, color: AppColors.primary),
          ),
          title: Text('Create playlist', style: AppTextStyles.cardTitle),
          onTap: () => _createPlaylist(context, ref),
        ),
        ListTile(
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.cloud_download_rounded,
                color: AppColors.primary),
          ),
          title: Text('Import playlist', style: AppTextStyles.cardTitle),
          subtitle:
              Text('From Spotify or YouTube Music', style: AppTextStyles.caption),
          onTap: () => showPlaylistImportSheet(context),
        ),
        ...playlists.map(
          (pl) => ListTile(
            leading: NetworkArtwork(
              url: pl.artwork,
              size: 52,
              radius: 10,
              icon: Icons.queue_music_rounded,
            ),
            title: Text(pl.title,
                style: AppTextStyles.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            subtitle: Text('${pl.tracks.length} songs',
                style: AppTextStyles.caption),
            onTap: () => context.push(AppRoutes.playlist(pl.id)),
          ),
        ),
      ],
    );
  }

  Future<void> _createPlaylist(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: const Text('New playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      final pl = await ref.read(playlistsProvider.notifier).create(name);
      if (context.mounted) context.push(AppRoutes.playlist(pl.id));
    }
  }
}

/// Local tab: songs imported from the device (files or a folder).
class _LocalTab extends ConsumerWidget {
  const _LocalTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localTracks = ref.watch(localTracksProvider);

    if (localTracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.library_music_rounded,
                size: 64, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text('No local songs yet', style: AppTextStyles.cardTitle),
            const SizedBox(height: 4),
            Text('Import audio files or a folder from your device.',
                style: AppTextStyles.caption, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => LibraryScreen._importLocal(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Import songs'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 200),
      children: [
        ListTile(
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.add_rounded, color: AppColors.primary),
          ),
          title: Text('Import songs', style: AppTextStyles.cardTitle),
          subtitle: Text('Add files or a folder', style: AppTextStyles.caption),
          onTap: () => LibraryScreen._importLocal(context, ref),
        ),
        ...localTracks.asMap().entries.map(
              (e) => TrackTile(
                track: e.value,
                queue: localTracks,
                index: e.key,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TrackTrailingActions(track: e.value),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 20, color: AppColors.textSecondary),
                      tooltip: 'Remove',
                      onPressed: () => ref
                          .read(localTracksProvider.notifier)
                          .remove(e.value.id),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// Favorites tab: saved albums (as album cards) followed by liked songs.
class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(savedAlbumsProvider);
    final savedPlaylists = ref.watch(savedPlaylistsProvider);
    final favorites = ref.watch(favoritesProvider);

    if (albums.isEmpty && savedPlaylists.isEmpty && favorites.isEmpty) {
      return const EmptyView(
        icon: Icons.favorite_border_rounded,
        message: 'No favorites yet',
        subtitle: 'Save albums, playlists or like songs to find them here.',
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 200),
      children: [
        if (albums.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Text('Saved albums', style: AppTextStyles.sectionTitle),
          ),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: albums.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) => AlbumCard(album: albums[i]),
            ),
          ),
        ],
        if (savedPlaylists.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text('Saved playlists', style: AppTextStyles.sectionTitle),
          ),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: savedPlaylists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) => GestureDetector(
                onTap: () =>
                    context.push(AppRoutes.playlist(savedPlaylists[i].id)),
                child: PlaylistCard(playlist: savedPlaylists[i], width: 150),
              ),
            ),
          ),
        ],
        if (favorites.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('Liked songs', style: AppTextStyles.sectionTitle),
          ),
          ...favorites.asMap().entries.map(
                (e) => TrackTile(
                  track: e.value,
                  queue: favorites,
                  index: e.key,
                  trailing: TrackTrailingActions(track: e.value),
                ),
              ),
        ],
      ],
    );
  }
}

class _TrackList extends StatelessWidget {
  const _TrackList({
    required this.tracks,
    required this.emptyMessage,
    required this.emptyIcon,
  });

  final List<Track> tracks;
  final String emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) {
      return EmptyView(icon: emptyIcon, message: emptyMessage);
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 200),
      itemCount: tracks.length,
      itemBuilder: (context, i) => TrackTile(
        track: tracks[i],
        queue: tracks,
        index: i,
        trailing: TrackTrailingActions(track: tracks[i]),
      ),
    );
  }
}

class _FollowedPodcasts extends ConsumerWidget {
  const _FollowedPodcasts({required this.ids});
  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ids.isEmpty) {
      return const EmptyView(
        icon: Icons.podcasts_rounded,
        message: 'No followed podcasts',
        subtitle: 'Follow shows to find them here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 200),
      itemCount: ids.length,
      itemBuilder: (context, i) {
        final id = ids[i];
        return ListTile(
          onTap: () => context.push(AppRoutes.podcast(id)),
          leading: const NetworkArtwork(
            url: '',
            size: 52,
            radius: 10,
            icon: Icons.podcasts_rounded,
          ),
          title: Text('Podcast', style: AppTextStyles.cardTitle),
          subtitle: Text('Followed', style: AppTextStyles.caption),
          trailing: IconButton(
            icon: const Icon(Icons.chevron_right_rounded,
                color: AppColors.textTertiary),
            onPressed: () => context.push(AppRoutes.podcast(id)),
          ),
        );
      },
    );
  }
}
