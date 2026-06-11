import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Title row above a Home/Library section, with an optional "See all" action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.onSeeAll,
    this.padding =
        const EdgeInsets.fromLTRB(20, 24, 20, 12),
  });

  final String title;
  final VoidCallback? onSeeAll;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: AppTextStyles.sectionTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Text('See all',
                  style: AppTextStyles.cardSubtitle
                      .copyWith(color: AppColors.primary)),
            ),
        ],
      ),
    );
  }
}
