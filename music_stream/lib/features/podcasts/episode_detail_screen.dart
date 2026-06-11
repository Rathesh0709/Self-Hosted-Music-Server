import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/podcast.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/download_button.dart';
import '../../shared/widgets/network_artwork.dart';
import 'widgets/podcast_controls_sheet.dart';

/// Navigation payload for the episode player (passed via GoRouter `extra`).
class EpisodeArgs {
  const EpisodeArgs({
    required this.episode,
    required this.podcast,
    required this.track,
  });

  final Episode episode;
  final Podcast podcast;
  final Track track;
}

/// Full episode player: rich episode details + transport controls.
///
/// Reached by tapping an episode in the podcast detail screen. Shows the
/// artwork, full (scrollable) description, publish date and duration, plus
/// play/pause, a seek bar, and podcast-style skip-back/forward controls.
class EpisodeDetailScreen extends ConsumerWidget {
  const EpisodeDetailScreen({super.key, required this.args});

  final EpisodeArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episode = args.episode;
    final podcast = args.podcast;
    final track = args.track;

    final current = ref.watch(playerProvider.select((s) => s.current));
    final isCurrent = current?.id == track.id;

    final date = episode.publishedAt;
    final meta = [
      if (date != null) '${date.day}/${date.month}/${date.year}',
      if (episode.duration != Duration.zero)
        Formatters.duration(episode.duration),
    ].join('  •  ');

    return AuraBackground(
      topColor: AppColors.tertiary,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(podcast.title,
              style: AppTextStyles.cardTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              icon: const Icon(Icons.timer_outlined),
              tooltip: 'Playback controls',
              onPressed: () => showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => const PodcastControlsSheet(),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 200),
          children: [
            Center(
              child: NetworkArtwork(
                url: episode.artwork.isEmpty ? podcast.artwork : episode.artwork,
                size: 200,
                radius: 20,
                icon: Icons.podcasts_rounded,
              ),
            ),
            const SizedBox(height: 20),
            Text(episode.title, style: AppTextStyles.headline),
            const SizedBox(height: 6),
            Text(
              episode.podcastName.isEmpty ? podcast.title : episode.podcastName,
              style: AppTextStyles.cardSubtitle
                  .copyWith(color: AppColors.primary),
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(meta, style: AppTextStyles.caption),
            ],
            const SizedBox(height: 20),
            _EpisodeControls(track: track, isCurrent: isCurrent),
            const SizedBox(height: 12),
            Row(
              children: [
                DownloadButton(track: track),
                IconButton(
                  icon: const Icon(Icons.add_to_queue_rounded),
                  color: AppColors.textSecondary,
                  tooltip: 'Add to queue',
                  onPressed: () {
                    ref.read(playerProvider.notifier).addToQueue(track);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          content: Text('Added "${episode.title}" to queue')));
                  },
                ),
              ],
            ),
            if (episode.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('About this episode', style: AppTextStyles.sectionTitle),
              const SizedBox(height: 8),
              Text(episode.description,
                  style: AppTextStyles.cardSubtitle.copyWith(height: 1.6)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Play/pause + seek bar + skip controls, bound to the shared player.
class _EpisodeControls extends ConsumerWidget {
  const _EpisodeControls({required this.track, required this.isCurrent});

  final Track track;
  final bool isCurrent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerProvider.notifier);
    final isPlaying =
        isCurrent && ref.watch(playerProvider.select((s) => s.isPlaying));

    final posData =
        ref.watch(positionProvider).valueOrNull ?? PositionData.zero;
    final duration = isCurrent ? posData.duration : track.duration;
    final position =
        isCurrent ? (posData.position > duration ? duration : posData.position)
            : Duration.zero;

    return Column(
      children: [
        if (isCurrent) ...[
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              min: 0,
              max: duration.inMilliseconds.toDouble().clamp(1, double.infinity),
              value: position.inMilliseconds
                  .clamp(0, duration.inMilliseconds)
                  .toDouble(),
              onChanged: (v) =>
                  controller.seek(Duration(milliseconds: v.round())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(Formatters.duration(position),
                    style: AppTextStyles.caption),
                Text(Formatters.duration(duration),
                    style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 34,
              icon: const Icon(Icons.replay_10_rounded),
              color: isCurrent ? AppColors.textPrimary : AppColors.textTertiary,
              onPressed: isCurrent
                  ? () => controller
                      .seek(position - const Duration(seconds: 10))
                  : null,
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () {
                if (isCurrent) {
                  controller.togglePlay();
                } else {
                  controller.playTracks([track], context: track.albumName);
                }
              },
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.5),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              iconSize: 34,
              icon: const Icon(Icons.forward_30_rounded),
              color: isCurrent ? AppColors.textPrimary : AppColors.textTertiary,
              onPressed: isCurrent
                  ? () => controller
                      .seek(position + const Duration(seconds: 30))
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
