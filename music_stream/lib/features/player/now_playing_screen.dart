import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:marquee/marquee.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/favorite_button.dart';
import '../../shared/widgets/download_button.dart';
import '../playlists/widgets/add_to_playlist_sheet.dart';
import 'widgets/lyrics_section.dart';
import 'widgets/queue_sheet.dart';
import 'widgets/rotating_artwork.dart';

/// Navigates to the track's album, closing the player first.
///
/// Capture the router BEFORE popping: after `maybePop()` the player's own
/// context is being torn down, so using it for `push` could resolve against a
/// defunct location and bounce to home. Holding the GoRouter avoids that.
void _goToAlbum(BuildContext context, Track track) {
  if (track.albumId.isEmpty) return;
  final router = GoRouter.of(context);
  Navigator.of(context).maybePop();
  router.push(AppRoutes.album(track.albumId));
}

/// Adds [track] to the current queue and shows a confirmation snackbar.
void _addToQueue(BuildContext context, WidgetRef ref, Track track) {
  ref.read(playerProvider.notifier).addToQueue(track);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('Added "${track.title}" to queue')));
}

/// Bottom-sheet menu of track actions (used by the top-bar overflow button).
void _showTrackMenu(BuildContext context, WidgetRef ref, Track track) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surfaceHigh,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: Text('Add to playlist', style: AppTextStyles.cardTitle),
            onTap: () {
              Navigator.pop(sheetCtx);
              AddToPlaylistSheet.show(context, track);
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_music_rounded),
            title: Text('Add to queue', style: AppTextStyles.cardTitle),
            onTap: () {
              Navigator.pop(sheetCtx);
              _addToQueue(context, ref, track);
            },
          ),
          if (track.albumId.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.album_rounded),
              title: Text('Go to album', style: AppTextStyles.cardTitle),
              onTap: () {
                Navigator.pop(sheetCtx);
                _goToAlbum(context, track);
              },
            ),
        ],
      ),
    ),
  );
}

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    if (!state.hasTrack) {
      return const Scaffold(
        body: Center(child: Text('Nothing playing')),
      );
    }
    final track = state.current!;
    final controller = ref.read(playerProvider.notifier);

    return AuraBackground(
      topColor: AppColors.primary,
      intensity: 1.4,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(track: track, contextLabel: state.context),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      NowPlayingArtwork(url: track.artwork),
                      const SizedBox(height: 28),
                      _TitleBlock(track: track),
                      const SizedBox(height: 16),
                      const _SeekBar(),
                      const SizedBox(height: 8),
                      _Controls(state: state, controller: controller),
                      const SizedBox(height: 20),
                      _BottomActions(track: track),
                      const SizedBox(height: 16),
                      LyricsSection(track: track),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.track, this.contextLabel = ''});
  final dynamic track;
  final String contextLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
            color: AppColors.textPrimary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: GestureDetector(
              onTap: track.albumId.isEmpty
                  ? null
                  : () => _goToAlbum(context, track),
              behavior: HitTestBehavior.opaque,
              child: Column(
                children: [
                  Text('PLAYING FROM',
                      style: AppTextStyles.caption
                          .copyWith(letterSpacing: 1.2)),
                  Text(
                      contextLabel.isNotEmpty
                          ? contextLabel
                          : (track.albumName.isEmpty
                              ? 'Aura Music'
                              : track.albumName),
                      style: AppTextStyles.cardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
          Consumer(
            builder: (context, ref, _) => IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              color: AppColors.textPrimary,
              onPressed: () => _showTrackMenu(context, ref, track as Track),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.track});
  final dynamic track;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 34,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final style = AppTextStyles.headline;
                      final tp = TextPainter(
                        text: TextSpan(text: track.title, style: style),
                        maxLines: 1,
                        textDirection: TextDirection.ltr,
                      )..layout();
                      if (tp.width <= constraints.maxWidth) {
                        return Text(track.title, style: style, maxLines: 1);
                      }
                      return Marquee(
                        text: track.title,
                        style: style,
                        blankSpace: 60,
                        velocity: 30,
                        pauseAfterRound: const Duration(seconds: 1),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Text(track.artistName,
                    style: AppTextStyles.body
                        .copyWith(color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          FavoriteButton(track: track, size: 28),
        ],
      ),
    );
  }
}

class _SeekBar extends ConsumerWidget {
  const _SeekBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posData = ref.watch(positionProvider).valueOrNull ?? PositionData.zero;
    final duration = posData.duration;
    final position = posData.position > duration ? duration : posData.position;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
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
              onChanged: (v) => ref
                  .read(playerProvider.notifier)
                  .seek(Duration(milliseconds: v.round())),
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
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.state, required this.controller});
  final PlayerUiState state;
  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.shuffle_rounded,
                color: state.shuffle
                    ? AppColors.primary
                    : AppColors.textSecondary),
            onPressed: controller.toggleShuffle,
          ),
          IconButton(
            iconSize: 36,
            icon: const Icon(Icons.skip_previous_rounded,
                color: AppColors.textPrimary),
            onPressed: controller.previous,
          ),
          IconButton(
            iconSize: 28,
            icon: const Icon(Icons.replay_10_rounded,
                color: AppColors.textSecondary),
            tooltip: 'Back 10s',
            onPressed: () =>
                controller.seekBy(const Duration(seconds: -10)),
          ),
          GestureDetector(
            onTap: controller.togglePlay,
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
              child: state.isBuffering
                  ? const Padding(
                      padding: EdgeInsets.all(22),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Icon(
                      state.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
            ),
          ),
          IconButton(
            iconSize: 28,
            icon: const Icon(Icons.forward_10_rounded,
                color: AppColors.textSecondary),
            tooltip: 'Forward 10s',
            onPressed: () =>
                controller.seekBy(const Duration(seconds: 10)),
          ),
          IconButton(
            iconSize: 36,
            icon: const Icon(Icons.skip_next_rounded,
                color: AppColors.textPrimary),
            onPressed: controller.next,
          ),
          IconButton(
            icon: Icon(
              state.repeat == AudioServiceRepeatMode.one
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
              color: state.repeat == AudioServiceRepeatMode.none
                  ? AppColors.textSecondary
                  : AppColors.primary,
            ),
            onPressed: controller.cycleRepeat,
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends ConsumerWidget {
  const _BottomActions({required this.track});
  final dynamic track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DownloadButton(track: track),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.playlist_add_rounded,
                    color: AppColors.textSecondary),
                tooltip: 'Add to playlist',
                onPressed: () =>
                    AddToPlaylistSheet.show(context, track as Track),
              ),
              IconButton(
                icon: const Icon(Icons.add_to_queue_rounded,
                    color: AppColors.textSecondary),
                tooltip: 'Add to queue',
                onPressed: () => _addToQueue(context, ref, track as Track),
              ),
              IconButton(
                icon: const Icon(Icons.queue_music_rounded,
                    color: AppColors.textSecondary),
                tooltip: 'Up next',
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const QueueSheet(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
