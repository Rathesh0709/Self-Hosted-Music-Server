import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/download_item.dart';
import '../../providers/download_provider.dart';
import '../../providers/player_provider.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/network_artwork.dart';
import '../../shared/widgets/state_views.dart';

/// Download manager — active queue + completed offline library + storage used.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(downloadProvider);
    final controller = ref.read(downloadProvider.notifier);
    final active = all
        .where((d) =>
            d.status == DownloadStatus.downloading ||
            d.status == DownloadStatus.queued ||
            d.status == DownloadStatus.paused)
        .toList();
    final completed = all.where((d) => d.isComplete).toList();
    final storage = ref.watch(storageUsedProvider);

    return AuraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        bottomNavigationBar: const MiniPlayer(),
        appBar: AppBar(
          title: const Text('Downloads'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: SafeArea(
          top: false,
          child: all.isEmpty
              ? const EmptyView(
                  icon: Icons.download_for_offline_rounded,
                  message: 'No downloads',
                  subtitle:
                      'Songs and episodes you download will play offline.',
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 200),
                  children: [
                    _StorageBar(
                        storageAsync: storage,
                        completedCount: completed.length),
                    if (active.isNotEmpty) ...[
                      _Header('Downloading (${active.length})'),
                      ...active.map((d) => _ActiveTile(
                            item: d,
                            onCancel: () => controller.cancel(d.id),
                            onRetry: () =>
                                controller.downloadTrack(d.track),
                          )),
                    ],
                    if (completed.isNotEmpty) ...[
                      _Header('Downloaded (${completed.length})'),
                      ...completed.asMap().entries.map((e) => _CompletedTile(
                            item: e.value,
                            onPlay: () => ref
                                .read(playerProvider.notifier)
                                .playTracks(
                                  completed.map((d) => d.track).toList(),
                                  startIndex: e.key,
                                  context: 'Downloads',
                                ),
                            onDelete: () => controller.delete(e.value),
                          )),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: Text(title, style: AppTextStyles.sectionTitle),
      );
}

class _StorageBar extends StatelessWidget {
  const _StorageBar(
      {required this.storageAsync, required this.completedCount});
  final AsyncValue<int> storageAsync;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final used = storageAsync.valueOrNull ?? 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.sd_storage_rounded, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Storage used', style: AppTextStyles.cardSubtitle),
              const SizedBox(height: 2),
              Text(Formatters.fileSize(used),
                  style: AppTextStyles.sectionTitle),
            ],
          ),
          const Spacer(),
          Text('$completedCount files', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _ActiveTile extends StatelessWidget {
  const _ActiveTile({
    required this.item,
    required this.onCancel,
    required this.onRetry,
  });

  final DownloadItem item;
  final VoidCallback onCancel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isPaused = item.status == DownloadStatus.paused ||
        item.status == DownloadStatus.failed;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          NetworkArtwork(url: item.track.artwork, size: 48, radius: 10),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.track.title,
                    style: AppTextStyles.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: item.progress == 0 ? null : item.progress,
                    minHeight: 4,
                    backgroundColor: AppColors.surfaceHigh,
                    valueColor: const AlwaysStoppedAnimation(
                        AppColors.primary),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isPaused
                      ? 'Paused'
                      : '${(item.progress * 100).toStringAsFixed(0)}%  •  '
                          '${Formatters.fileSize(item.downloadedBytes)} / '
                          '${Formatters.fileSize(item.totalBytes)}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(isPaused
                ? Icons.refresh_rounded
                : Icons.close_rounded),
            color: AppColors.textSecondary,
            onPressed: isPaused ? onRetry : onCancel,
          ),
        ],
      ),
    );
  }
}

class _CompletedTile extends StatelessWidget {
  const _CompletedTile({
    required this.item,
    required this.onPlay,
    required this.onDelete,
  });

  final DownloadItem item;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.error.withValues(alpha: 0.2),
        child: const Icon(Icons.delete_rounded, color: AppColors.error),
      ),
      child: ListTile(
        onTap: onPlay,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading:
            NetworkArtwork(url: item.track.artwork, size: 48, radius: 10),
        title: Text(item.track.title,
            style: AppTextStyles.cardTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${item.track.artistName} • ${Formatters.fileSize(item.totalBytes)}',
          style: AppTextStyles.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.download_done_rounded,
            color: AppColors.success),
      ),
    );
  }
}
