import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/podcast_provider.dart';
import '../../../shared/widgets/glass_container.dart';

/// Bottom sheet exposing podcast-specific controls: playback speed + sleep
/// timer.
class PodcastControlsSheet extends ConsumerWidget {
  const PodcastControlsSheet({super.key});

  static const _speeds = [0.8, 1.0, 1.25, 1.5, 1.75, 2.0];
  static const _timers = [15, 30, 45, 60];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(podcastSpeedProvider);
    final timer = ref.watch(sleepTimerProvider);

    return GlassContainer(
      borderRadius: 28,
      opacity: 0.9,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Playback speed', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: _speeds.map((s) {
              final selected = s == speed;
              return ChoiceChip(
                label: Text('${s}x'),
                selected: selected,
                onSelected: (_) {
                  ref.read(podcastSpeedProvider.notifier).state = s;
                  ref.read(playerProvider.notifier).setSpeed(s);
                },
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceVariant,
                labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textSecondary),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Sleep timer', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: [
              ..._timers.map((m) {
                final selected = timer?.inMinutes == m;
                return ChoiceChip(
                  label: Text('$m min'),
                  selected: selected,
                  onSelected: (_) => ref
                      .read(sleepTimerProvider.notifier)
                      .set(Duration(minutes: m)),
                  selectedColor: AppColors.tertiary,
                  backgroundColor: AppColors.surfaceVariant,
                  labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary),
                );
              }),
              ChoiceChip(
                label: const Text('Off'),
                selected: timer == null,
                onSelected: (_) =>
                    ref.read(sleepTimerProvider.notifier).cancel(),
                selectedColor: AppColors.surfaceHigh,
                backgroundColor: AppColors.surfaceVariant,
                labelStyle: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
