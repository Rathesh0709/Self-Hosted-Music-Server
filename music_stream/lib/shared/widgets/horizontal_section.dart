import 'package:flutter/material.dart';

import 'section_header.dart';

/// Generic titled horizontal carousel used across Home / Library / Podcasts.
class HorizontalSection extends StatelessWidget {
  const HorizontalSection({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 210,
    this.onSeeAll,
    this.itemExtent = 150,
  });

  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final VoidCallback? onSeeAll;
  final double itemExtent;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, onSeeAll: onSeeAll),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            physics: const BouncingScrollPhysics(),
            itemCount: itemCount,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: itemBuilder,
          ),
        ),
      ],
    );
  }
}
