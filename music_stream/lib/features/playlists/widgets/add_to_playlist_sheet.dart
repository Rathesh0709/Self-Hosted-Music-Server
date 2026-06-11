import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/track.dart';
import '../../../providers/playlist_provider.dart';
import '../../../shared/widgets/network_artwork.dart';

/// Bottom sheet that adds [track] to an existing playlist or a new one.
class AddToPlaylistSheet extends ConsumerWidget {
  const AddToPlaylistSheet({super.key, required this.track});
  final Track track;

  static Future<void> show(BuildContext context, Track track) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceHigh,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddToPlaylistSheet(track: track),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add to playlist', style: AppTextStyles.headline),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.auraGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white),
              ),
              title: Text('New playlist', style: AppTextStyles.cardTitle),
              onTap: () => _createAndAdd(context, ref),
            ),
            if (playlists.isNotEmpty) const Divider(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: playlists.length,
                itemBuilder: (context, i) {
                  final pl = playlists[i];
                  final already = pl.tracks.any((t) => t.id == track.id);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: NetworkArtwork(
                      url: pl.artwork,
                      size: 48,
                      radius: 10,
                      icon: Icons.queue_music_rounded,
                    ),
                    title: Text(pl.title,
                        style: AppTextStyles.cardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    subtitle: Text('${pl.tracks.length} songs',
                        style: AppTextStyles.caption),
                    trailing: already
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.success)
                        : const Icon(Icons.add_rounded,
                            color: AppColors.textSecondary),
                    onTap: already
                        ? null
                        : () async {
                            await ref
                                .read(playlistsProvider.notifier)
                                .addTrack(pl.id, track);
                            if (context.mounted) Navigator.pop(context);
                          },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createAndAdd(BuildContext context, WidgetRef ref) async {
    final name = await _promptName(context);
    if (name == null) return;
    final pl = await ref
        .read(playlistsProvider.notifier)
        .create(name, tracks: [track]);
    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added to "${pl.title}"')),
      );
    }
  }

  Future<String?> _promptName(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text('New playlist', style: AppTextStyles.cardTitle),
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
  }
}
