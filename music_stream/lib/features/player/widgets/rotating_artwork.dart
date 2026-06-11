import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/network_artwork.dart';

/// Large, static album art for the Now Playing screen.
///
/// (Previously a rotating vinyl; the spin was removed — it caused a continuous
/// 60fps repaint that drained battery and heated the device, and the user
/// didn't want it.) A rounded square with a soft branded glow.
class NowPlayingArtwork extends StatelessWidget {
  const NowPlayingArtwork({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width.clamp(0, 460) * 0.78;
    return Center(
      child: Container(
        width: size.toDouble(),
        height: size.toDouble(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.30),
              blurRadius: 60,
              spreadRadius: 2,
            ),
          ],
        ),
        child: NetworkArtwork(
          url: url,
          size: size.toDouble(),
          radius: 24,
        ),
      ),
    );
  }
}
