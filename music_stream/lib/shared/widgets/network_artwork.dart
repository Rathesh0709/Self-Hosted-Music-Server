import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Cap decode width so large 500x500 art doesn't decode at full size for a
/// small tile. Scales by device pixel ratio; null (no cap) when size unknown.
int? _decodeCacheWidth(double? logicalWidth) {
  if (logicalWidth == null || logicalWidth <= 0) return null;
  final dpr = ui.PlatformDispatcher.instance.views.isNotEmpty
      ? ui.PlatformDispatcher.instance.views.first.devicePixelRatio
      : 2.0;
  return (logicalWidth * dpr).clamp(64, 1000).round();
}

/// Cached, rounded artwork with a branded gradient placeholder for empty/
/// failed images.
class NetworkArtwork extends StatelessWidget {
  const NetworkArtwork({
    super.key,
    required this.url,
    this.size,
    this.width,
    this.height,
    this.radius = 12,
    this.circle = false,
    this.icon = Icons.music_note_rounded,
  });

  final String url;
  final double? size;
  final double? width;
  final double? height;
  final double radius;
  final bool circle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final borderRadius =
        circle ? null : BorderRadius.circular(radius);

    Widget placeholder() => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            shape: circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: borderRadius,
          ),
          child: Icon(icon, color: AppColors.textTertiary, size: 28),
        );

    final child = (url.isEmpty)
        ? placeholder()
        : CachedNetworkImage(
            imageUrl: url,
            width: w,
            height: h,
            fit: BoxFit.cover,
            // Decode at ~2x the display size instead of full 500x500 — far less
            // memory/decode work, which reduces jank, battery and heat.
            memCacheWidth: _decodeCacheWidth(w),
            placeholder: (_, __) => placeholder(),
            errorWidget: (_, __, ___) => placeholder(),
          );

    if (circle) {
      return ClipOval(child: child);
    }
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}
