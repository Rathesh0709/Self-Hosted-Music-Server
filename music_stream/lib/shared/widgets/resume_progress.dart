import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../providers/player_provider.dart';
import '../../services/storage/hive_service.dart';

/// Shows how far the user has listened into [trackId] as a thin progress bar
/// (and, when [showLabel], a "12:30 left" / position label). Reads the saved
/// resume point from Hive, but follows the live position when this track is the
/// one currently playing — so it updates in real time and persists on quit.
class ResumeProgress extends ConsumerWidget {
  const ResumeProgress({
    super.key,
    required this.trackId,
    this.total = Duration.zero,
    this.showLabel = false,
  });

  final String trackId;
  final Duration total;
  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentId = ref.watch(playerProvider.select((s) => s.current?.id));
    final isCurrent = currentId == trackId;

    Duration position = HiveService.instance.playbackPosition(trackId);
    Duration duration = total;
    if (isCurrent) {
      final live = ref.watch(positionProvider).valueOrNull;
      if (live != null) {
        position = live.position;
        if (live.duration > Duration.zero) duration = live.duration;
      }
    }

    if (position <= Duration.zero || duration <= Duration.zero) {
      return const SizedBox.shrink();
    }
    final fraction =
        (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final remaining = duration - position;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 3,
            backgroundColor: AppColors.surfaceHigh,
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(height: 4),
          Text(
            fraction >= 0.99
                ? 'Finished'
                : '${Formatters.duration(position)} • ${Formatters.duration(remaining)} left',
            style: AppTextStyles.caption,
          ),
        ],
      ],
    );
  }
}
