import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Tiny pill showing where a track's audio comes from: JioSaavn / YouTube /
/// Cache. Renders nothing for unknown/empty sources.
class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source});
  final String source;

  @override
  Widget build(BuildContext context) {
    final s = source.toLowerCase();
    final (label, color) = switch (s) {
      'jiosaavn' => ('SAAVN', AppColors.success),
      'youtube' => ('YT', AppColors.error),
      'cache' => ('CACHE', AppColors.secondary),
      _ => ('', AppColors.textTertiary),
    };
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }
}
