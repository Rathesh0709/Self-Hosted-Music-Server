import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../features/playlists/widgets/add_to_playlist_sheet.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import 'download_button.dart';
import 'favorite_button.dart';
import 'network_artwork.dart';
import 'source_badge.dart';

/// A single track row. Tapping plays it within [queue] (or alone).
/// Shows an equalizer indicator when it is the currently playing track.
class TrackTile extends ConsumerWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.queue,
    this.index,
    this.showArtwork = true,
    this.showIndex = false,
    this.trailing,
    this.dense = false,
    this.contextLabel = '',
    this.onTap,
  });

  final Track track;
  final List<Track>? queue;
  final int? index;
  final bool showArtwork;
  final bool showIndex;
  final Widget? trailing;
  final bool dense;

  /// Overrides the default tap-to-play behaviour when provided.
  final VoidCallback? onTap;

  /// "PLAYING FROM" label for the resulting queue.
  final String contextLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerProvider.select((s) => s.current));
    final isPlaying = ref.watch(playerProvider.select((s) => s.isPlaying));
    final isCurrent = current?.id == track.id;

    return InkWell(
      onTap: onTap ??
          () {
            final controller = ref.read(playerProvider.notifier);
            if (queue != null && index != null) {
              controller.playTracks(queue!,
                  startIndex: index!, context: contextLabel);
            } else {
              controller.playTrack(track, context: contextLabel);
            }
          },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: dense ? 6 : 8),
        child: Row(
          children: [
            if (showIndex)
              SizedBox(
                width: 28,
                child: isCurrent
                    ? const _PlayingBars()
                    : Text(
                        '${track.trackNumber == 0 ? (index ?? 0) + 1 : track.trackNumber}',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.cardSubtitle,
                      ),
              ),
            if (showArtwork) ...[
              NetworkArtwork(url: track.artwork, size: dense ? 44 : 52, radius: 10),
              const SizedBox(width: 14),
            ] else
              const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    track.title,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: isCurrent
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (track.source.isNotEmpty) ...[
                        SourceBadge(source: track.source),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          track.artistName,
                          style: AppTextStyles.cardSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isCurrent && isPlaying && !showIndex)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: _PlayingBars(),
              ),
            if (trailing != null)
              trailing!
            else if (track.duration != Duration.zero)
              Text(Formatters.duration(track.duration),
                  style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

/// Compact actions trailing widget (favorite + add-to-queue + add-to-playlist).
class TrackTrailingActions extends ConsumerWidget {
  const TrackTrailingActions({
    super.key,
    required this.track,
    this.showAddToPlaylist = true,
  });
  final Track track;
  final bool showAddToPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FavoriteButton(track: track, size: 20),
        DownloadButton(track: track, size: 20),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_to_queue_rounded, size: 20),
          color: AppColors.textSecondary,
          tooltip: 'Add to queue',
          onPressed: () {
            ref.read(playerProvider.notifier).addToQueue(track);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text('Added "${track.title}" to queue')),
              );
          },
        ),
        if (showAddToPlaylist)
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.playlist_add_rounded, size: 20),
            color: AppColors.textSecondary,
            tooltip: 'Add to playlist',
            onPressed: () => AddToPlaylistSheet.show(context, track),
          ),
      ],
    );
  }
}

/// Animated three-bar "now playing" equalizer.
class _PlayingBars extends StatefulWidget {
  const _PlayingBars();

  @override
  State<_PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<_PlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final phase = (i * 0.3 + _c.value) % 1.0;
              final h = 6 + (phase * 12);
              return Container(
                width: 3,
                height: h,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
