import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/playlist.dart';
import '../../models/track.dart';
import '../../providers/download_provider.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/track_tile.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});
  final String playlistId;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  bool _reordering = false;

  @override
  Widget build(BuildContext context) {
    final playlist = ref.watch(
      playlistsProvider.select(
        (list) => list.where((p) => p.id == widget.playlistId).firstOrNull,
      ),
    );

    if (playlist == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(
          icon: Icons.queue_music_rounded,
          message: 'Playlist not found',
        ),
      );
    }

    final tracks = playlist.tracks;
    final isSaved =
        ref.watch(savedPlaylistsProvider).any((p) => p.id == playlist.id);

    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      body: AuraBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.transparent,
                title: Text(playlist.title, style: AppTextStyles.cardTitle),
                actions: [
                  if (tracks.length > 1)
                    IconButton(
                      icon: Icon(_reordering
                          ? Icons.check_rounded
                          : Icons.swap_vert_rounded),
                      tooltip: _reordering ? 'Done' : 'Reorder songs',
                      color: _reordering ? AppColors.primary : null,
                      onPressed: () =>
                          setState(() => _reordering = !_reordering),
                    ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: 'Delete playlist',
                    onPressed: () => _confirmDelete(context),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      NetworkArtwork(
                        url: playlist.artwork,
                        size: 180,
                        radius: 18,
                        icon: Icons.queue_music_rounded,
                      ),
                      const SizedBox(height: 16),
                      Text(playlist.title,
                          style: AppTextStyles.displayLarge,
                          textAlign: TextAlign.center),
                      const SizedBox(height: 4),
                      Text('${tracks.length} songs',
                          style: AppTextStyles.cardSubtitle),
                      const SizedBox(height: 16),
                      if (tracks.isNotEmpty)
                        _PlaylistActions(
                          playlist: playlist,
                          isSaved: isSaved,
                        ),
                    ],
                  ),
                ),
              ),
              if (tracks.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyView(
                    icon: Icons.music_note_rounded,
                    message: 'No songs yet',
                    subtitle: 'Add songs from search or your library.',
                  ),
                )
              else if (_reordering)
                SliverReorderableList(
                  itemCount: tracks.length,
                  onReorderItem: (oldIndex, newIndex) => ref
                      .read(playlistsProvider.notifier)
                      .reorder(playlist.id, oldIndex, newIndex),
                  itemBuilder: (context, i) {
                    final t = tracks[i];
                    return Material(
                      key: ValueKey(t.id),
                      color: Colors.transparent,
                      child: ListTile(
                        leading: NetworkArtwork(
                            url: t.artwork, size: 48, radius: 8),
                        title: Text(t.title,
                            style: AppTextStyles.cardTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        subtitle: Text(t.artistName,
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: ReorderableDragStartListener(
                          index: i,
                          child: const Icon(Icons.drag_handle_rounded,
                              color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  },
                )
              else
                SliverList.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, i) => TrackTile(
                    track: tracks[i],
                    queue: tracks,
                    index: i,
                    contextLabel: playlist.title,
                    trailing: _TrackRowActions(
                      playlistId: playlist.id,
                      track: tracks[i],
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 180)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: const Text('Delete playlist?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(playlistsProvider.notifier).delete(widget.playlistId);
      if (context.mounted) context.pop();
    }
  }
}

/// Playlist-level actions: Play all, shuffle, Save, Download.
class _PlaylistActions extends ConsumerWidget {
  const _PlaylistActions({required this.playlist, required this.isSaved});

  final Playlist playlist;
  final bool isSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerProvider.notifier);
    final tracks = playlist.tracks;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary),
              onPressed: () =>
                  controller.playTracks(tracks, context: playlist.title),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play all'),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () async {
                await controller.playTracks(tracks, context: playlist.title);
                await controller.toggleShuffle();
              },
              icon: const Icon(Icons.shuffle_rounded),
              color: AppColors.textSecondary,
              tooltip: 'Shuffle',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                ref.read(savedPlaylistsProvider.notifier).toggle(playlist);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                      content: Text(isSaved
                          ? 'Removed "${playlist.title}" from library'
                          : 'Saved "${playlist.title}" to library')));
              },
              icon: Icon(isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded),
              label: Text(isSaved ? 'Saved' : 'Save playlist'),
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
                ref.read(downloadProvider.notifier).downloadAll(tracks);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                      content: Text('Downloading "${playlist.title}"')));
              },
              icon: const Icon(Icons.download_rounded),
              color: AppColors.textSecondary,
              tooltip: 'Download playlist',
            ),
          ],
        ),
      ],
    );
  }
}

/// Per-song trailing actions in a playlist: the shared favorite / download /
/// queue / add-to-playlist set, plus a remove-from-this-playlist button.
class _TrackRowActions extends ConsumerWidget {
  const _TrackRowActions({required this.playlistId, required this.track});

  final String playlistId;
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TrackTrailingActions(track: track, showAddToPlaylist: false),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline_rounded,
              size: 20, color: AppColors.textSecondary),
          tooltip: 'Remove from playlist',
          onPressed: () => ref
              .read(playlistsProvider.notifier)
              .removeTrack(playlistId, track.id),
        ),
      ],
    );
  }
}
