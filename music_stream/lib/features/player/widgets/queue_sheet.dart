import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../providers/player_provider.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/network_artwork.dart';

/// Up-next queue presented as a draggable bottom sheet with reordering.
class QueueSheet extends ConsumerWidget {
  const QueueSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final controller = ref.read(playerProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return GlassContainer(
          borderRadius: 28,
          opacity: 0.85,
          color: AppColors.surface,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textTertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Text('Up next', style: AppTextStyles.sectionTitle),
                    const Spacer(),
                    Text('${state.queue.length} tracks',
                        style: AppTextStyles.caption),
                  ],
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  scrollController: scrollController,
                  padding: const EdgeInsets.only(bottom: 40),
                  itemCount: state.queue.length,
                  onReorder: (oldIndex, newIndex) {
                    // ReorderableListView reports newIndex assuming the moved
                    // item is still present; adjust for the post-removal index.
                    final target =
                        newIndex > oldIndex ? newIndex - 1 : newIndex;
                    controller.reorderQueue(oldIndex, target);
                  },
                  itemBuilder: (context, i) {
                    final track = state.queue[i];
                    final isCurrent = i == state.queueIndex;
                    return ListTile(
                      key: ValueKey('${track.id}-$i'),
                      onTap: () => controller.skipTo(i),
                      leading: NetworkArtwork(
                          url: track.artwork, size: 46, radius: 8),
                      title: Text(track.title,
                          style: AppTextStyles.cardTitle.copyWith(
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      subtitle: Text(track.artistName,
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.textTertiary, size: 20),
                            tooltip: 'Remove from queue',
                            onPressed: isCurrent
                                ? null
                                : () => controller.removeFromQueue(i),
                          ),
                          ReorderableDragStartListener(
                            index: i,
                            child: const Icon(Icons.drag_handle_rounded,
                                color: AppColors.textTertiary),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}
