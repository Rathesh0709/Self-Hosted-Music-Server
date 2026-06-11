import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/track.dart';
import '../../providers/library_provider.dart';

/// Heart toggle wired to the favorites provider, with a little pop animation.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.track, this.size = 24});

  final Track track;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.any((t) => t.id == track.id);
    return IconButton(
      iconSize: size,
      onPressed: () => ref.read(favoritesProvider.notifier).toggle(track),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: Icon(
          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          key: ValueKey(isFav),
          color: isFav ? AppColors.tertiary : AppColors.textSecondary,
        ),
      ),
    );
  }
}
