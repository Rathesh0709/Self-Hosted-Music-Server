import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/download_provider.dart';
import '../../providers/library_provider.dart';
import '../../providers/recommendation_provider.dart';
import '../../router/app_routes.dart';
import '../../shared/widgets/aura_background.dart';
import '../../shared/widgets/glass_container.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider).length;
    final downloads =
        ref.watch(downloadProvider).where((d) => d.isComplete).length;
    final played = ref.watch(recentlyPlayedProvider).length;
    final storage = ref.watch(storageUsedProvider).valueOrNull ?? 0;
    final user = ref.watch(authProvider).user;

    return AuraBackground(
      intensity: 1.2,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 200),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  gradient: AppColors.auraGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text('AM',
                      style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
                child: Text(user?.displayName ?? 'Aura Listener',
                    style: AppTextStyles.headline)),
            Center(
                child: Text(user?.email ?? 'Premium • Offline enabled',
                    style: AppTextStyles.cardSubtitle)),
            const SizedBox(height: 24),
            _StatsRow(
              played: played,
              favorites: favorites,
              downloads: downloads,
            ),
            const SizedBox(height: 8),
            _Section(title: 'Listening', children: [
              _Item(
                icon: Icons.download_rounded,
                label: 'Downloads',
                trailing: '$downloads',
                onTap: () => context.push(AppRoutes.downloads),
              ),
              _Item(
                icon: Icons.sd_storage_rounded,
                label: 'Storage used',
                trailing: Formatters.fileSize(storage),
              ),
              _Item(
                icon: Icons.favorite_rounded,
                label: 'Liked songs',
                trailing: '$favorites',
              ),
            ]),
            _Section(title: 'App', children: [
              _Item(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () => context.push(AppRoutes.settings),
              ),
              _Item(
                icon: Icons.palette_outlined,
                label: 'Theme',
                trailing: 'AMOLED Dark',
              ),
              _Item(
                icon: Icons.cleaning_services_outlined,
                label: 'Clear cache',
                onTap: () => _clearCache(context, ref),
              ),
              _Item(
                icon: Icons.logout_rounded,
                label: 'Log out',
                onTap: () => _logout(context, ref),
              ),
            ]),
            const SizedBox(height: 12),
            Center(
              child: Text('${AppConstants.appName} v1.0.0',
                  style: AppTextStyles.caption),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    ref.read(recentlyPlayedProvider.notifier).refresh();
    messenger.showSnackBar(
      const SnackBar(content: Text('Cache cleared')),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    // The router's redirect sends us to /login once auth state flips.
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.played,
    required this.favorites,
    required this.downloads,
  });

  final int played;
  final int favorites;
  final int downloads;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(value: '$played', label: 'Played'),
            _divider(),
            _Stat(value: '$favorites', label: 'Liked'),
            _divider(),
            _Stat(value: '$downloads', label: 'Offline'),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 32,
        color: AppColors.textTertiary.withValues(alpha: 0.2),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => AppColors.primaryGradient.createShader(r),
          child: Text(value,
              style: AppTextStyles.headline.copyWith(color: Colors.white)),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text(title, style: AppTextStyles.sectionTitle),
        ),
        ...children,
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 20),
      ),
      title: Text(label, style: AppTextStyles.body),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(trailing!, style: AppTextStyles.cardSubtitle),
          if (onTap != null)
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textTertiary),
        ],
      ),
    );
  }
}
