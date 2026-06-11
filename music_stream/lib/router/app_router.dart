import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/album/album_screen.dart';
import '../features/artist/artist_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/player/now_playing_screen.dart';
import '../features/playlists/playlist_detail_screen.dart';
import '../features/podcasts/episode_detail_screen.dart';
import '../features/podcasts/podcast_detail_screen.dart';
import '../features/podcasts/podcasts_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/settings_screen.dart';
import '../features/search/search_screen.dart';
import '../features/shell/main_shell.dart';
import '../providers/auth_provider.dart';
import 'app_routes.dart';

/// Slide-up transition used for the full-screen player.
CustomTransitionPage<void> _slideUp(Widget child, GoRouterState state) {
  return CustomTransitionPage(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    child: child,
    transitionsBuilder: (context, animation, _, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

final _rootKey = GlobalKey<NavigatorState>();

/// App router as a provider so it can react to auth state for redirects.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(authRouterRefreshProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;
      final onSplash = loc == AppRoutes.splash;

      // Until the initial token check resolves, hold on the splash screen so
      // the app never flashes Home before bouncing to Login.
      if (!auth.isKnown) {
        return onSplash ? null : AppRoutes.splash;
      }

      final onAuthScreen =
          loc == AppRoutes.login || loc == AppRoutes.register;

      if (!auth.isAuthenticated) {
        return onAuthScreen ? null : AppRoutes.login;
      }
      // Authenticated users shouldn't sit on splash/login/register.
      if (onAuthScreen || onSplash) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, __) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.search,
              builder: (_, __) => const SearchScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.library,
              builder: (_, __) => const LibraryScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.podcasts,
              builder: (_, __) => const PodcastsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, __) => const ProfileScreen(),
            ),
          ]),
        ],
      ),

      // Full-screen / detail routes (above the shell).
      GoRoute(
        path: '/artist/:id',
        name: AppRoutes.artistName,
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            ArtistScreen(artistId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/album/:id',
        name: AppRoutes.albumName,
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            AlbumScreen(albumId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/podcast/:id',
        name: AppRoutes.podcastName,
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            PodcastDetailScreen(podcastId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.episode,
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            EpisodeDetailScreen(args: state.extra as EpisodeArgs),
      ),
      GoRoute(
        path: '/playlist/:id',
        name: AppRoutes.playlistName,
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            PlaylistDetailScreen(playlistId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.downloads,
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const DownloadsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.nowPlaying,
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _slideUp(const NowPlayingScreen(), state),
      ),
    ],
  );
});
