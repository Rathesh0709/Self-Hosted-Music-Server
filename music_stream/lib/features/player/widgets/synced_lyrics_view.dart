import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/script_fonts.dart';
import '../../../models/lyric_line.dart';
import '../../../providers/player_provider.dart';

/// Karaoke-style synced lyrics. Highlights the active line (larger + primary
/// colour) based on the player position and auto-scrolls to keep it centred.
class SyncedLyricsView extends ConsumerStatefulWidget {
  const SyncedLyricsView({super.key, required this.lines});

  final List<LyricLine> lines;

  @override
  ConsumerState<SyncedLyricsView> createState() => _SyncedLyricsViewState();
}

class _SyncedLyricsViewState extends ConsumerState<SyncedLyricsView> {
  static const double _itemExtent = 52;
  static const double _viewHeight = 300;

  final ScrollController _scroll = ScrollController();
  int _activeIndex = -1;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int _indexFor(double seconds) {
    final lines = widget.lines;
    // Last line whose timestamp is <= the current position.
    int lo = 0, hi = lines.length - 1, found = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].time <= seconds) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }

  void _scrollTo(int index) {
    if (!_scroll.hasClients) return;
    final target =
        (index * _itemExtent) - (_viewHeight / 2) + (_itemExtent / 2);
    final max = _scroll.position.maxScrollExtent;
    _scroll.animateTo(
      target.clamp(0.0, max),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final seconds = ref.watch(
      positionProvider.select(
        (p) => (p.valueOrNull?.position ?? Duration.zero).inMilliseconds / 1000.0,
      ),
    );

    final index = _indexFor(seconds);
    if (index != _activeIndex) {
      _activeIndex = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && index >= 0) _scrollTo(index);
      });
    }

    return SizedBox(
      height: _viewHeight,
      child: ShaderMask(
        // Fade the top/bottom edges for a polished lyric pane.
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: [0.0, 0.12, 0.88, 1.0],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: ListView.builder(
          controller: _scroll,
          itemExtent: _itemExtent,
          padding: const EdgeInsets.symmetric(vertical: 8),
          physics: const BouncingScrollPhysics(),
          itemCount: widget.lines.length,
          itemBuilder: (context, i) {
            final line = widget.lines[i];
            final active = i == index;
            final base = (active
                    ? AppTextStyles.sectionTitle
                    : AppTextStyles.cardSubtitle)
                .copyWith(
              color: active ? AppColors.textPrimary : AppColors.textTertiary,
              height: 1.2,
            );
            return Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: scriptTextStyle(line.text, base),
                textAlign: TextAlign.center,
                child: Text(
                  line.text.isEmpty ? '♪' : line.text,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
