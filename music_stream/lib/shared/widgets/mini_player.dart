import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/player_provider.dart';
import '../../router/app_routes.dart';
import 'glass_container.dart';
import 'network_artwork.dart';

/// Persistent mini player shown above the bottom navigation whenever a track
/// is loaded. Tapping expands to the Now Playing screen.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    if (!state.hasTrack) return const SizedBox.shrink();
    final track = state.current!;
    final controller = ref.read(playerProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: GestureDetector(
        onTap: () => context.push(AppRoutes.nowPlaying),
        child: Hero(
          tag: 'mini-player',
          child: GlassContainer(
            borderRadius: 18,
            opacity: 0.55,
            blurred: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      NetworkArtwork(
                          url: track.artwork, size: 44, radius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(track.title,
                                style: AppTextStyles.cardTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(track.artistName,
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: controller.previous,
                        icon: const Icon(Icons.skip_previous_rounded),
                        color: AppColors.textSecondary,
                      ),
                      _PlayPauseButton(
                        isPlaying: state.isPlaying,
                        isBuffering: state.isBuffering,
                        onTap: controller.togglePlay,
                      ),
                      IconButton(
                        onPressed: controller.next,
                        icon: const Icon(Icons.skip_next_rounded),
                        color: AppColors.textPrimary,
                      ),
                    ],
                  ),
                ),
                const _MiniProgressBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Isolated progress line — only this tiny widget rebuilds on each position
/// tick, instead of the whole mini player (and its container).
class _MiniProgressBar extends ConsumerWidget {
  const _MiniProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(positionProvider).maybeWhen(
          data: (p) => p.duration.inMilliseconds == 0
              ? 0.0
              : (p.position.inMilliseconds / p.duration.inMilliseconds)
                  .clamp(0.0, 1.0),
          orElse: () => 0.0,
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 2.5,
        backgroundColor: AppColors.surfaceHigh,
        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
  });

  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
        ),
        child: isBuffering
            ? const Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
              ),
      ),
    );
  }
}
