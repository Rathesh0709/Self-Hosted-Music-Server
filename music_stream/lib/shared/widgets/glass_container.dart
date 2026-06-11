import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Frosted-glass surface used for the bottom nav, mini player, sheets, etc.
///
/// Set [blurred] to false for *persistent* surfaces (bottom nav, mini player):
/// a real-time [BackdropFilter] over the scrolling content runs the GPU every
/// frame (battery + heat). A solid translucent fill looks nearly identical and
/// is essentially free. Keep [blurred] true for transient sheets.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blur = 24,
    this.opacity = 0.6,
    this.padding,
    this.border = true,
    this.color,
    this.blurred = true,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final double opacity;
  final EdgeInsetsGeometry? padding;
  final bool border;
  final Color? color;
  final bool blurred;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    // Persistent surfaces: opaque-enough solid fill, no per-frame blur.
    final fillOpacity = blurred ? opacity : (opacity + 0.32).clamp(0.0, 1.0);
    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: (color ?? AppColors.surfaceVariant).withValues(alpha: fillOpacity),
        borderRadius: radius,
        border: border
            ? Border.all(
                color: Colors.white.withValues(alpha: 0.08), width: 1)
            : null,
      ),
      child: child,
    );

    if (!blurred) {
      return ClipRRect(borderRadius: radius, child: inner);
    }

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: inner,
      ),
    );
  }
}
