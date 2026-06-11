/// Centralized route paths + names for GoRouter.
class AppRoutes {
  AppRoutes._();

  static const home = '/home';
  static const search = '/search';
  static const library = '/library';
  static const podcasts = '/podcasts';
  static const profile = '/profile';

  static const settings = '/settings';
  static const downloads = '/downloads';
  static const nowPlaying = '/player';

  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';

  static const episode = '/episode';

  static const artistName = 'artist';
  static const albumName = 'album';
  static const podcastName = 'podcast';
  static const playlistName = 'playlist';

  static String artist(String id) => '/artist/$id';
  static String album(String id) => '/album/$id';
  static String podcast(String id) => '/podcast/$id';
  static String playlist(String id) => '/playlist/$id';
}
