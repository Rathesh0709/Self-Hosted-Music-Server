import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/script_fonts.dart';
import '../../../models/track.dart';
import '../../../providers/lyrics_provider.dart';
import '../../../shared/widgets/glass_container.dart';
import 'synced_lyrics_view.dart';

/// Lyrics panel with two tabs:
///   • "Lyrics"  — fast JioSaavn plain lyrics (default).
///   • "Synced"  — lrclib karaoke lyrics (loaded lazily when first opened).
class LyricsSection extends ConsumerStatefulWidget {
  const LyricsSection({super.key, required this.track});
  final Track track;

  @override
  ConsumerState<LyricsSection> createState() => _LyricsSectionState();
}

class _LyricsSectionState extends ConsumerState<LyricsSection>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lyrics_outlined,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text('Lyrics', style: AppTextStyles.cardTitle),
              ],
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: AppTextStyles.cardTitle,
              unselectedLabelStyle: AppTextStyles.cardSubtitle,
              dividerColor: Colors.transparent,
              padding: EdgeInsets.zero,
              tabs: const [
                Tab(text: 'Lyrics'),
                Tab(text: 'Synced'),
              ],
            ),
            const SizedBox(height: 14),
            // Keep both tab bodies alive so switching is instant and the synced
            // view keeps its scroll position.
            SizedBox(
              height: 320,
              child: TabBarView(
                controller: _tabs,
                children: [
                  _PlainLyricsTab(track: widget.track),
                  _SyncedLyricsTab(track: widget.track),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// JioSaavn plain lyrics (with script-aware fonts).
class _PlainLyricsTab extends ConsumerWidget {
  const _PlainLyricsTab({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async =
        ref.watch(lyricsProvider(LyricsRequest(track, LyricsSource.jiosaavn)));
    return async.when(
      loading: () => const _LyricsLoading(),
      error: (_, __) => const _LyricsMessage('Lyrics unavailable.'),
      data: (result) {
        if (result == null || !result.hasPlain) {
          return _LyricsMessage('No lyrics found for "${track.title}".');
        }
        final base = AppTextStyles.cardSubtitle.copyWith(height: 1.7);
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Text(
            result.plain!,
            style: scriptTextStyle(result.plain!, base),
          ),
        );
      },
    );
  }
}

/// lrclib time-synced karaoke lyrics.
class _SyncedLyricsTab extends ConsumerWidget {
  const _SyncedLyricsTab({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async =
        ref.watch(lyricsProvider(LyricsRequest(track, LyricsSource.lrclib)));
    return async.when(
      loading: () => const _LyricsLoading(label: 'Finding synced lyrics…'),
      error: (_, __) => const _LyricsMessage('Synced lyrics unavailable.'),
      data: (result) {
        if (result == null || !result.hasSynced) {
          // lrclib sometimes has only plain text; show it rather than nothing.
          if (result != null && result.hasPlain) {
            final base = AppTextStyles.cardSubtitle.copyWith(height: 1.7);
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(result.plain!,
                  style: scriptTextStyle(result.plain!, base)),
            );
          }
          return const _LyricsMessage('No synced lyrics for this track.');
        }
        return SyncedLyricsView(lines: result.synced!);
      },
    );
  }
}

class _LyricsLoading extends StatelessWidget {
  const _LyricsLoading({this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.primary),
        ),
        if (label != null) ...[
          const SizedBox(height: 12),
          Text(label!, style: AppTextStyles.caption),
        ],
      ],
    );
  }
}

class _LyricsMessage extends StatelessWidget {
  const _LyricsMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Text(
        message,
        style: AppTextStyles.cardSubtitle.copyWith(height: 1.6),
      ),
    );
  }
}
