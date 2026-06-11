import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Ambient AMOLED background with soft gradient "aura" blobs.
///
/// The glow comes purely from large radial gradients that fade to transparent
/// — no per-frame `BackdropFilter` blur, which was a major source of dropped
/// frames while scrolling. Cheap to repaint.
class AuraBackground extends StatelessWidget {
  const AuraBackground({
    super.key,
    required this.child,
    this.topColor,
    this.intensity = 1.0,
  });

  final Widget child;
  final Color? topColor;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final accent = topColor ?? AppColors.primary;
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.background)),
        Positioned(
          top: -160,
          left: -120,
          child: _Blob(color: accent.withValues(alpha: 0.32 * intensity)),
        ),
        Positioned(
          top: 20,
          right: -140,
          child: _Blob(
              color: AppColors.secondary.withValues(alpha: 0.20 * intensity)),
        ),
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Large, soft radial gradient — reads as a blurred glow without any blur
    // filter. RepaintBoundary isolates it from the scrolling content above.
    return RepaintBoundary(
      child: Container(
        width: 420,
        height: 420,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
