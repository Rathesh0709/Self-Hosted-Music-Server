import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/player_provider.dart';
import '../../services/api/wake_service.dart';
import '../../shared/widgets/glass_container.dart';
import '../../shared/widgets/mini_player.dart';

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

const _navItems = [
  _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
  _NavItem(Icons.search_outlined, Icons.search_rounded, 'Search'),
  _NavItem(Icons.library_music_outlined, Icons.library_music_rounded, 'Library'),
  _NavItem(Icons.podcasts_outlined, Icons.podcasts_rounded, 'Podcasts'),
  _NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
];

/// Persistent scaffold hosting the [StatefulNavigationShell] branches, a
/// glassy bottom navigation bar, and the persistent mini player.
///
/// On wide layouts (tablet/desktop) the bottom bar becomes a NavigationRail.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Surface playback errors (e.g. no torrent source found) as a snackbar.
    ref.listen(playerErrorProvider, (_, next) {
      final msg = next.valueOrNull;
      if (msg != null && msg.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    });

    final useRail = !Responsive.isMobile(context);

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            _SideRail(
              currentIndex: navigationShell.currentIndex,
              onSelect: _goBranch,
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: navigationShell),
                  const _WakingBanner(),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: MiniPlayer(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _WakingBanner(),
          const MiniPlayer(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: GlassContainer(
              borderRadius: 28,
              opacity: 0.5,
              blurred: false,
              child: SizedBox(
                height: 64,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_navItems.length, (i) {
                    final selected = navigationShell.currentIndex == i;
                    return _BottomNavButton(
                      item: _navItems[i],
                      selected: selected,
                      onTap: () => _goBranch(i),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown while the backend PC is being woken from sleep (see [WakeService]).
class _WakingBanner extends StatelessWidget {
  const _WakingBanner();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: WakeService.instance.isWaking,
      builder: (context, waking, _) {
        if (!waking) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text('Waking server…',
                    style: TextStyle(color: AppColors.textPrimary)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              decoration: BoxDecoration(
                gradient: selected ? AppColors.primaryGradient : null,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                color: selected ? Colors.white : AppColors.textTertiary,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color:
                    selected ? AppColors.textPrimary : AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      backgroundColor: AppColors.surface,
      selectedIndex: currentIndex,
      onDestinationSelected: onSelect,
      labelType: NavigationRailLabelType.all,
      groupAlignment: -0.7,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: ShaderMask(
          shaderCallback: (r) => AppColors.auraGradient.createShader(r),
          child: const Icon(Icons.graphic_eq_rounded,
              color: Colors.white, size: 32),
        ),
      ),
      selectedIconTheme: const IconThemeData(color: AppColors.primary),
      unselectedIconTheme:
          const IconThemeData(color: AppColors.textTertiary),
      selectedLabelTextStyle: const TextStyle(
          color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle:
          const TextStyle(color: AppColors.textTertiary),
      destinations: _navItems
          .map((i) => NavigationRailDestination(
                icon: Icon(i.icon),
                selectedIcon: Icon(i.activeIcon),
                label: Text(i.label),
              ))
          .toList(),
    );
  }
}
