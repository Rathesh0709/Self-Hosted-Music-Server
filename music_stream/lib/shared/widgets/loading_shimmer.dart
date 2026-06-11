import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/theme/app_colors.dart';

/// Reusable shimmer primitives for skeleton loading states.
class AuraShimmer extends StatelessWidget {
  const AuraShimmer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: AppColors.shimmerBase[0],
        highlightColor: AppColors.shimmerBase[1],
        child: child,
      );
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.radius = 12,
    this.circle = false,
  });

  final double? width;
  final double? height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Horizontal carousel skeleton.
class CarouselShimmer extends StatelessWidget {
  const CarouselShimmer({super.key, this.itemCount = 4, this.itemSize = 150});
  final int itemCount;
  final double itemSize;

  @override
  Widget build(BuildContext context) {
    return AuraShimmer(
      child: SizedBox(
        height: itemSize + 50,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: itemCount,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (_, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: itemSize, height: itemSize, radius: 16),
              const SizedBox(height: 10),
              ShimmerBox(width: itemSize * 0.8, height: 12),
              const SizedBox(height: 6),
              ShimmerBox(width: itemSize * 0.5, height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vertical list skeleton (track tiles).
class ListShimmer extends StatelessWidget {
  const ListShimmer({super.key, this.itemCount = 6});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return AuraShimmer(
      child: Column(
        children: List.generate(
          itemCount,
          (_) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                const ShimmerBox(width: 52, height: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBox(width: 160, height: 12),
                      SizedBox(height: 8),
                      ShimmerBox(width: 90, height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
