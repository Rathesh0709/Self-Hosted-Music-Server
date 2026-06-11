import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/download_item.dart';
import '../../models/track.dart';
import '../../providers/download_provider.dart';

/// Download toggle showing idle / progress / done states.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({super.key, required this.track, this.size = 24});

  final Track track;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadProvider);
    final controller = ref.read(downloadProvider.notifier);
    DownloadItem? item;
    for (final d in downloads) {
      if (d.id == track.id) {
        item = d;
        break;
      }
    }

    if (item == null || item.status == DownloadStatus.failed) {
      return IconButton(
        iconSize: size,
        onPressed: () => controller.downloadTrack(track),
        icon: const Icon(Icons.arrow_circle_down_outlined,
            color: AppColors.textSecondary),
      );
    }

    switch (item.status) {
      case DownloadStatus.completed:
        return IconButton(
          iconSize: size,
          onPressed: () => controller.delete(item!),
          icon: const Icon(Icons.check_circle_rounded,
              color: AppColors.success),
        );
      case DownloadStatus.downloading:
      case DownloadStatus.queued:
        return SizedBox(
          width: size + 12,
          height: size + 12,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: item.progress == 0 ? null : item.progress,
                  color: AppColors.primary,
                ),
              ),
              GestureDetector(
                onTap: () => controller.cancel(track.id),
                child: const Icon(Icons.stop_rounded,
                    size: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      case DownloadStatus.paused:
      case DownloadStatus.failed:
        return IconButton(
          iconSize: size,
          onPressed: () => controller.downloadTrack(track),
          icon: const Icon(Icons.refresh_rounded,
              color: AppColors.warning),
        );
    }
  }
}
