# Graph Report - music_stream  (2026-06-08)

## Corpus Check
- 144 files · ~50,201 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1635 nodes · 2791 edges · 123 communities (114 shown, 9 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 44 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Services Jiosaavn|Services Jiosaavn]]
- [[_COMMUNITY_Services Discovery|Services Discovery]]
- [[_COMMUNITY_Services Podcasts|Services Podcasts]]
- [[_COMMUNITY_Providers Player|Providers Player]]
- [[_COMMUNITY_Theme System|Theme System]]
- [[_COMMUNITY_Storage Hive|Storage Hive]]
- [[_COMMUNITY_Network Artwork|Network Artwork]]
- [[_COMMUNITY_Aura Audio Handler|Aura Audio Handler]]
- [[_COMMUNITY_Static Artwork|Static Artwork]]
- [[_COMMUNITY_Lyrics Provider|Lyrics Provider]]
- [[_COMMUNITY_Podcasts Screen|Podcasts Screen]]
- [[_COMMUNITY_Services Torrentmanager|Services Torrentmanager]]
- [[_COMMUNITY_Track Tile|Track Tile]]
- [[_COMMUNITY_Search Search|Search Search]]
- [[_COMMUNITY_Add To Playlist|Add To Playlist]]
- [[_COMMUNITY_Endpoint Auth|Endpoint Auth]]
- [[_COMMUNITY_Features Auth|Features Auth]]
- [[_COMMUNITY_Widgets Horizontal|Widgets Horizontal]]
- [[_COMMUNITY_Providers Auth|Providers Auth]]
- [[_COMMUNITY_Constants App|Constants App]]
- [[_COMMUNITY_Services Cache|Services Cache]]
- [[_COMMUNITY_Auth Splash Gate|Auth Splash Gate]]
- [[_COMMUNITY_Shell Main|Shell Main]]
- [[_COMMUNITY_Profile Settings|Profile Settings]]
- [[_COMMUNITY_Models Track|Models Track]]
- [[_COMMUNITY_Router App|Router App]]
- [[_COMMUNITY_Profile Profile|Profile Profile]]
- [[_COMMUNITY_Models Podcast|Models Podcast]]
- [[_COMMUNITY_Repositories History|Repositories History]]
- [[_COMMUNITY_Home Discovery Feed|Home Discovery Feed]]
- [[_COMMUNITY_Player Now|Player Now]]
- [[_COMMUNITY_Api Api|Api Api]]
- [[_COMMUNITY_Synced Lyrics Karaoke|Synced Lyrics Karaoke]]
- [[_COMMUNITY_Services Youtube|Services Youtube]]
- [[_COMMUNITY_Models Download|Models Download]]
- [[_COMMUNITY_Providers Local|Providers Local]]
- [[_COMMUNITY_Services Lrclib|Services Lrclib]]
- [[_COMMUNITY_Auth Bootstrap Flow|Auth Bootstrap Flow]]
- [[_COMMUNITY_Models Playlist|Models Playlist]]
- [[_COMMUNITY_Services Auth|Services Auth]]
- [[_COMMUNITY_Widgets Loading|Widgets Loading]]
- [[_COMMUNITY_Models Album|Models Album]]
- [[_COMMUNITY_Providers Playlist|Providers Playlist]]
- [[_COMMUNITY_Mini Player Detail|Mini Player Detail]]
- [[_COMMUNITY_Repositories Album|Repositories Album]]
- [[_COMMUNITY_Api Api|Api Api]]
- [[_COMMUNITY_Providers Recommendation|Providers Recommendation]]
- [[_COMMUNITY_Download Download|Download Download]]
- [[_COMMUNITY_Library Library|Library Library]]
- [[_COMMUNITY_Models Artist|Models Artist]]
- [[_COMMUNITY_Utils Responsive|Utils Responsive]]
- [[_COMMUNITY_Podcasts Podcasts|Podcasts Podcasts]]
- [[_COMMUNITY_Data Models|Data Models]]
- [[_COMMUNITY_Community 53|Community 53]]
- [[_COMMUNITY_Models Search|Models Search]]
- [[_COMMUNITY_Widgets Network|Widgets Network]]
- [[_COMMUNITY_Models Lyrics|Models Lyrics]]
- [[_COMMUNITY_Hive Persistence|Hive Persistence]]
- [[_COMMUNITY_Home Home|Home Home]]
- [[_COMMUNITY_Widgets Glass|Widgets Glass]]
- [[_COMMUNITY_Providers Podcast|Providers Podcast]]
- [[_COMMUNITY_Errors Exceptions|Errors Exceptions]]
- [[_COMMUNITY_Repositories Download|Repositories Download]]
- [[_COMMUNITY_Widgets State|Widgets State]]
- [[_COMMUNITY_Models User|Models User]]
- [[_COMMUNITY_Podcasts Podcasts|Podcasts Podcasts]]
- [[_COMMUNITY_Widgets Auth|Widgets Auth]]
- [[_COMMUNITY_Lib Main|Lib Main]]
- [[_COMMUNITY_Repositories Artist|Repositories Artist]]
- [[_COMMUNITY_Community 69|Community 69]]
- [[_COMMUNITY_Community 70|Community 70]]
- [[_COMMUNITY_Player Now|Player Now]]
- [[_COMMUNITY_Dio Api Client|Dio Api Client]]
- [[_COMMUNITY_Mini Player|Mini Player]]
- [[_COMMUNITY_Songs Table Schema|Songs Table Schema]]
- [[_COMMUNITY_Community 75|Community 75]]
- [[_COMMUNITY_Repositories Podcast|Repositories Podcast]]
- [[_COMMUNITY_Utils Json|Utils Json]]
- [[_COMMUNITY_Lib App|Lib App]]
- [[_COMMUNITY_Providers Player|Providers Player]]
- [[_COMMUNITY_Utils Formatters|Utils Formatters]]
- [[_COMMUNITY_Community 81|Community 81]]
- [[_COMMUNITY_Aura Background|Aura Background]]
- [[_COMMUNITY_Queue Management|Queue Management]]
- [[_COMMUNITY_Community 84|Community 84]]
- [[_COMMUNITY_Community 85|Community 85]]
- [[_COMMUNITY_Community 86|Community 86]]
- [[_COMMUNITY_Community 87|Community 87]]
- [[_COMMUNITY_Community 88|Community 88]]
- [[_COMMUNITY_Community 89|Community 89]]
- [[_COMMUNITY_Community 90|Community 90]]
- [[_COMMUNITY_Community 91|Community 91]]
- [[_COMMUNITY_Community 92|Community 92]]
- [[_COMMUNITY_Community 93|Community 93]]
- [[_COMMUNITY_Community 94|Community 94]]
- [[_COMMUNITY_Community 95|Community 95]]
- [[_COMMUNITY_Community 96|Community 96]]
- [[_COMMUNITY_Community 97|Community 97]]
- [[_COMMUNITY_Community 98|Community 98]]
- [[_COMMUNITY_Community 99|Community 99]]
- [[_COMMUNITY_Community 100|Community 100]]
- [[_COMMUNITY_Community 101|Community 101]]
- [[_COMMUNITY_Community 102|Community 102]]
- [[_COMMUNITY_Community 103|Community 103]]
- [[_COMMUNITY_Community 104|Community 104]]
- [[_COMMUNITY_Community 105|Community 105]]
- [[_COMMUNITY_Community 106|Community 106]]
- [[_COMMUNITY_Community 122|Community 122]]

## God Nodes (most connected - your core abstractions)
1. `playerProvider` - 24 edges
2. `build` - 18 edges
3. `playlistsProvider` - 17 edges
4. `recentlyPlayedProvider` - 16 edges
5. `downloadProvider` - 15 edges
6. `build` - 14 edges
7. `positionProvider` - 14 edges
8. `HiveService` - 14 edges
9. `ApiClient` - 13 edges
10. `authProvider` - 12 edges

## Surprising Connections (you probably didn't know these)
- `becauseYouListenedProvider` --semantically_similar_to--> `PlayerController`  [INFERRED] [semantically similar]
  lib/providers/recommendation_provider.dart → lib/providers/player_provider.dart
- `build` --references--> `positionProvider`  [EXTRACTED]
  lib/features/player/widgets/synced_lyrics_view.dart → lib/providers/player_provider.dart
- `_episodeToTrack` --shares_data_with--> `EpisodeArgs`  [INFERRED]
  lib/features/podcasts/podcast_detail_screen.dart → lib/features/podcasts/episode_detail_screen.dart
- `_clearCache` --references--> `recentlyPlayedProvider`  [EXTRACTED]
  lib/features/profile/profile_screen.dart → lib/providers/recommendation_provider.dart
- `_logout` --references--> `authProvider`  [EXTRACTED]
  lib/features/profile/profile_screen.dart → lib/providers/auth_provider.dart

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Theme Composition (AppTheme from AppColors + AppTextStyles)** — theme_app_theme_apptheme, theme_app_colors_appcolors, theme_app_text_styles_apptextstyles [INFERRED 0.85]
- **Auth flow: splash gate, login (remember me), register** — auth_splash_screen_splashscreen, auth_login_screen_loginscreen, auth_register_screen_registerscreen, widgets_auth_field_authfield, concept_auth_splash_gate, concept_remember_me_login [INFERRED 0.85]
- **Tabbed lyrics + synced karaoke + script fonts** — widgets_lyrics_section_lyricssection, widgets_synced_lyrics_view_syncedlyricsview, concept_tabbed_lyrics, concept_synced_lyrics_karaoke, concept_script_font_detection [INFERRED 0.85]
- **MainShell hosts Home/Search/Library/Podcasts/Profile branches** — shell_main_shell_mainshell, home_home_screen_homescreen, search_search_screen_searchscreen, library_library_screen_libraryscreen, podcasts_podcasts_screen_podcastsscreen, profile_profile_screen_profilescreen [INFERRED 0.75]
- **App Bootstrap Chain (main → Hive + AudioService + ProviderScope → AuraApp)** — main_main, app_auraapp, constants_app_constants_appconstants [INFERRED 0.75]
- **Lyrics Data Model** — models_lyric_line_lyricline, models_lyrics_result_lyricsresult [INFERRED 0.85]
- **Auth session: AuthController → AuthRepository → ApiClient + HiveService (token, rememberMe, verify)** — providers_auth_provider_authcontroller, repositories_auth_repository_authrepository, api_api_client_apiclient, storage_hive_service_hiveservice, concept_auth_bootstrap_flow, concept_remember_me_logout_fix [INFERRED 0.85]
- **Offline downloads: DownloadController → DownloadRepository → DownloadService + HiveService** — providers_download_provider_downloadcontroller, repositories_download_repository_downloadrepository, download_download_service_downloadservice, storage_hive_service_hiveservice [INFERRED 0.85]
- **Lyrics data flow: lyricsProvider → ApiClient.getMap → /api/lyrics?source=** — providers_lyrics_provider_lyricsprovider, api_api_client_apiclient, api_api_endpoints_apiendpoints, concept_lyrics_provider [INFERRED 0.85]
- **Local persistence consumers: favorites, playlists, local tracks, recents, followed podcasts via HiveService** — providers_library_provider_favoritescontroller, providers_playlist_provider_playlistscontroller, providers_local_tracks_provider_localtrackscontroller, providers_recommendation_provider_recentlyplayedcontroller, providers_podcast_provider_followedpodcastscontroller, storage_hive_service_hiveservice, concept_hive_persistence [INFERRED 0.75]
- **Scroll-performance strategies: no per-frame blur, downsampled images, RepaintBoundary** — concept_glass_container, concept_aura_background, concept_network_artwork [INFERRED 0.65]
- **Mini player composed of glass container, artwork, and isolated progress bar** — widgets_mini_player_miniplayer, widgets_glass_container_glasscontainer, widgets_network_artwork_networkartwork, widgets_mini_player_miniprogressbar [INFERRED 0.75]
- **Track tile row composes artwork, source badge, and trailing actions** — widgets_track_tile_tracktile, widgets_network_artwork_networkartwork, widgets_source_badge_sourcebadge, widgets_track_tile_tracktrailingactions [INFERRED 0.75]
- **Trailing actions: favorite, download, add-to-queue, add-to-playlist** — widgets_track_tile_tracktrailingactions, widgets_favorite_button_favoritebutton, widgets_download_button_downloadbutton [INFERRED 0.75]
- **aura.db schema tables** — db_database_migrate, concept_songs_table_schema, db_database_db [INFERRED 0.85]
- **Home discovery feed routes aggregated by /home** — routes_discovery_home, routes_discovery_popularalbums, routes_discovery_newreleases, routes_discovery_recommended, routes_discovery_hindisongs, routes_discovery_englishsongs, routes_discovery_trending_artists, routes_discovery_featured_playlists [INFERRED 0.85]
- **Torrent search + magnet + stream pipeline** — routes_torrentsearch_handler, routes_stream_handler, routes_play_handler [INFERRED 0.75]
- **Account-level recently-played sync flow** — repositories_history_repository_historyrepository, providers_recommendation_provider_recentlyplayedcontroller, providers_player_provider_playercontroller, providers_core_providers_historyrepositoryprovider [INFERRED 0.85]
- **Episode player navigation flow** — podcasts_podcast_detail_screen_podcastdetailscreen, podcasts_episode_detail_screen_episodeargs, podcasts_episode_detail_screen_episodedetailscreen, router_app_router_routerprovider [INFERRED 0.85]
- **Autoplay radio queue extension flow** — providers_player_provider_playercontroller, providers_core_providers_searchrepositoryprovider, providers_core_providers_audiohandlerprovider [INFERRED 0.75]
- **Account-level recently-played history flow** — services_history_gethistory, services_history_addhistory, routes_api_router, services_auth_requireauth [INFERRED 0.85]
- **Discovery feed aggregation (compute + disk cache + JioSaavn)** — services_discovery_cachefirst, services_discoverycache_setcached, services_jiosaavn_gettrendingsongs, services_discovery_warmdiscovery [INFERRED 0.85]
- **JioSaavn DES-decrypt to playable stream URL** — services_jiosaavn_decryptdownloadurls, services_jiosaavn_beststreamurl, services_jiosaavn_mapsong [INFERRED 0.85]
- **Hybrid playback resolution: cache -> JioSaavn -> yt-dlp** — services_resolver_resolveplayback, services_youtube_resolveaudio, services_resolver_hybrid_pipeline [INFERRED 0.85]
- **Unified podcast search: RSS + JioSaavn + YouTube fallback** — services_podcastservice_searchpodcastsunified, services_podcasts_searchpodcasts, services_youtube_searchvideos [INFERRED 0.85]
- **Torrent streaming fallback via Prowlarr + WebTorrent** — services_torrentsearch_findmusictorrent, services_prowlarr_searchprowlarr, services_torrentmanager_addtorrent [INFERRED 0.75]

## Communities (123 total, 9 thin omitted)

### Community 0 - "Services Jiosaavn"
Cohesion: 0.06
Nodes (42): DartProject, RegisterPlugins(), PluginRegistry, Point, RECT, MessageHandler(), OnCreate(), Create() (+34 more)

### Community 1 - "Services Discovery"
Cohesion: 0.11
Nodes (22): FlPluginRegistry, fl_register_plugins(), FlView, GApplication, gboolean, gchar, GObject, GtkApplication (+14 more)

### Community 2 - "Services Podcasts"
Cohesion: 0.13
Nodes (13): findTorrent(), getAlbumTracks(), getArtistAlbums(), getStreamUrl(), searchMusic(), AlbumDetailView(), ArtistDetailView(), formatDuration() (+5 more)

### Community 3 - "Providers Player"
Cohesion: 0.05
Nodes (41): AudioProcessingState, AudioServiceRepeatMode, addToQueue, buffered, context, copyWith, current, cycleRepeat (+33 more)

### Community 4 - "Theme System"
Cohesion: 0.05
Nodes (38): app_colors.dart, app_text_styles.dart, Theme System (AMOLED dark, Plus Jakarta Sans), package:flutter/services.dart, static const Color, static const LinearGradient, static const List, static TextStyle get (+30 more)

### Community 5 - "Storage Hive"
Cohesion: 0.04
Nodes (47): Box get, package:hive_flutter/hive_flutter.dart, static final HiveService, addRecentlyPlayed, addRecentSearch, allDownloads, allPlaylists, _auth (+39 more)

### Community 6 - "Network Artwork"
Cohesion: 0.18
Nodes (16): Artist, NetworkArtwork (cached + downsampled images), network_artwork.dart, ../../router/app_routes.dart, StatelessWidget, album, AlbumCard, artist (+8 more)

### Community 7 - "Aura Audio Handler"
Cohesion: 0.06
Nodes (32): addQueueItem, addTrackToQueue, dispose, _init, lastError, moveQueueItem, pause, play (+24 more)

### Community 8 - "Static Artwork"
Cohesion: 0.10
Nodes (24): Episode, episode_detail_screen.dart, Episode player screen reached from podcast detail, Podcast, args, episode, EpisodeArgs, isCurrent (+16 more)

### Community 9 - "Lyrics Provider"
Cohesion: 0.18
Nodes (13): Lyrics Provider (jiosaavn/lrclib source family), ../models/lyrics_result.dart, hashCode, isSynced, lyricsProvider, LyricsRequest, LyricsSource, operator (+5 more)

### Community 10 - "Podcasts Screen"
Cohesion: 0.15
Nodes (12): build, createState, dispose, _email, _error, _formKey, _loading, _password (+4 more)

### Community 11 - "Services Torrentmanager"
Cohesion: 0.09
Nodes (22): dependencies, react, react-dom, devDependencies, eslint, @eslint/js, eslint-plugin-react-hooks, eslint-plugin-react-refresh (+14 more)

### Community 12 - "Track Tile"
Cohesion: 0.09
Nodes (21): AnimationController, Track Tile (row with queue/playlist actions), TrackTrailingActions (favorite/download/add-to-queue/add-to-playlist), ../../features/playlists/widgets/add_to_playlist_sheet.dart, source_badge.dart, build, source, SourceBadge (+13 more)

### Community 13 - "Search Search"
Cohesion: 0.12
Nodes (15): ../../providers/search_provider.dart, _controller, createState, _debounce, dispose, _focus, focusNode, _GroupedResults (+7 more)

### Community 14 - "Add To Playlist"
Cohesion: 0.13
Nodes (15): Add to Playlist, package:flutter/material.dart, package:flutter_riverpod/flutter_riverpod.dart, ../../providers/player_provider.dart, ../../../providers/playlist_provider.dart, ../../../providers/podcast_provider.dart, ../../shared/widgets/network_artwork.dart, _createAndAdd (+7 more)

### Community 15 - "Endpoint Auth"
Cohesion: 0.09
Nodes (21): 1. Overview, 2.1 Runtime / deps, 2.2 Services (`src/services/`, each isolated), 2.3 JioSaavn details (important), 2.4 SQLite (`src/db/database.js`), 2.5 HTTP API (mounted in `src/server.js`), 2.6 Stability, 2.7 Verified latencies (+13 more)

### Community 16 - "Features Auth"
Cohesion: 0.11
Nodes (32): app_routes.dart, Auth-gated router redirect holding on splash until token resolves, core/theme/app_theme.dart, ../features/album/album_screen.dart, ../features/artist/artist_screen.dart, ../features/auth/login_screen.dart, ../features/auth/register_screen.dart, ../features/auth/splash_screen.dart (+24 more)

### Community 17 - "Widgets Horizontal"
Cohesion: 0.20
Nodes (9): IndexedWidgetBuilder, build, height, HorizontalSection, itemBuilder, itemCount, itemExtent, onSeeAll (+1 more)

### Community 18 - "Providers Auth"
Cohesion: 0.07
Nodes (34): ChangeNotifier, Auth Bootstrap Flow, Remember Me + Spurious Logout Fix (verify only logs out on 401), ../models/user.dart, package:flutter/foundation.dart, AuthController, authRepositoryProvider, AuthRouterRefresh (+26 more)

### Community 19 - "Constants App"
Cohesion: 0.06
Nodes (31): AuraApp root widget, App Bootstrap (main.dart: Hive, AudioService, orientation), Text Scaling Clamp (AuraApp MediaQuery), AppConstants, appName, audioNotificationChannelId, audioNotificationChannelName, baseUrl (+23 more)

### Community 20 - "Services Cache"
Cohesion: 0.29
Nodes (6): build, SplashScreen, Auth Splash Gate (no home flash), ../../core/theme/app_text_styles.dart, Why splash gate: shown during initial auth check so app never flashes Home before redirecting unauthenticated users to Login, ../../shared/widgets/aura_background.dart

### Community 21 - "Auth Splash Gate"
Cohesion: 0.14
Nodes (13): AsyncValue, _ActiveTile, completedCount, _CompletedTile, _Header, item, onCancel, onDelete (+5 more)

### Community 22 - "Shell Main"
Cohesion: 0.25
Nodes (14): ../../core/theme/app_colors.dart, download_button.dart, favorite_button.dart, ../../models/download_item.dart, ../../models/track.dart, ../../providers/download_provider.dart, ../../providers/library_provider.dart, Track (+6 more)

### Community 23 - "Profile Settings"
Cohesion: 0.12
Nodes (16): children, createState, _gaplessPlayback, _Group, label, _normalizeVolume, onChanged, options (+8 more)

### Community 24 - "Models Track"
Cohesion: 0.10
Nodes (19): albumId, albumName, artistId, artistName, artwork, copyWith, duration, fileIdx (+11 more)

### Community 25 - "Router App"
Cohesion: 0.10
Nodes (20): album, albumName, artist, artistName, downloads, episode, home, library (+12 more)

### Community 26 - "Profile Profile"
Cohesion: 0.11
Nodes (17): children, _clearCache, _divider, downloads, favorites, icon, _Item, label (+9 more)

### Community 27 - "Models Podcast"
Cohesion: 0.10
Nodes (19): Duration?, artwork, author, category, description, duration, episodeCount, episodes (+11 more)

### Community 28 - "Repositories History"
Cohesion: 0.25
Nodes (8): Account-level recently-played sync (universal across devices), historyRepositoryProvider, RecentlyPlayedController, add, _api, fetch, HistoryRepository, WidgetsBindingObserver

### Community 29 - "Home Discovery Feed"
Cohesion: 0.10
Nodes (37): featuredPlaylists, trendingArtists, Home Discovery Feed (pinned playlists, hindi/english/artists), ConsumerWidget, FutureProvider, _AlbumFeed, _BecauseYouListenedSection, build (+29 more)

### Community 30 - "Player Now"
Cohesion: 0.10
Nodes (23): Autoplay radio: extend queue with related songs on completion, Capture router before popping the player, package:marquee/marquee.dart, _addToQueue, _BottomActions, contextLabel, controller, _Controls (+15 more)

### Community 31 - "Api Api"
Cohesion: 0.12
Nodes (16): album, ApiEndpoints, artist, englishSongs, hindiSongs, home, lyrics, newReleases (+8 more)

### Community 32 - "Synced Lyrics Karaoke"
Cohesion: 0.14
Nodes (14): ../../../models/lyric_line.dart, ScrollController, _activeIndex, build, createState, dispose, _indexFor, _itemExtent (+6 more)

### Community 33 - "Services Youtube"
Cohesion: 0.14
Nodes (10): Any, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, Bool, AppDelegate, Bool, AppDelegate (+2 more)

### Community 34 - "Models Download"
Cohesion: 0.13
Nodes (15): DateTime?, copyWith, createdAt, downloadedBytes, DownloadItem, DownloadStatus, filePath, fromMap (+7 more)

### Community 35 - "Providers Local"
Cohesion: 0.22
Nodes (8): import, importDirectory, localImportServiceProvider, _ref, _refresh, remove, Ref, ../services/local_import_service.dart

### Community 36 - "Services Lrclib"
Cohesion: 0.14
Nodes (16): _submit, build, createState, dispose, _email, _error, _formKey, _loading (+8 more)

### Community 37 - "Auth Bootstrap Flow"
Cohesion: 0.15
Nodes (12): ../../../core/utils/script_fonts.dart, ../../../providers/lyrics_provider.dart, ../../shared/widgets/glass_container.dart, TabController, createState, dispose, label, _LyricsLoading (+4 more)

### Community 38 - "Models Playlist"
Cohesion: 0.18
Nodes (10): artwork, curator, description, fromJson, id, Playlist, props, title (+2 more)

### Community 39 - "Services Auth"
Cohesion: 0.18
Nodes (12): _FollowedPodcastsSection, build, _PodcastHomeFeed, _PodcastSearchResults, podcastRepositoryProvider, followedPodcastSummariesProvider, podcastHomeProvider, podcastSearchProvider (+4 more)

### Community 40 - "Widgets Loading"
Cohesion: 0.20
Nodes (10): Script Font Detection (Tamil U+0B80, Devanagari U+0900), Synced Lyrics Karaoke View (auto-scroll, highlight), Tabbed Lyrics UI (Lyrics + Synced tabs), package:google_fonts/google_fonts.dart, Why two lyrics tabs: fast JioSaavn plain default + lazy lrclib synced, return, synced_lyrics_view.dart, base (+2 more)

### Community 41 - "Models Album"
Cohesion: 0.13
Nodes (14): Duration get, artistId, artistName, artwork, fromJson, id, isSingle, props (+6 more)

### Community 42 - "Providers Playlist"
Cohesion: 0.14
Nodes (13): ../../models/playlist.dart, isFavorite, isSaved, toggle, addTrack, byId, _copyWithTracks, create (+5 more)

### Community 43 - "Mini Player Detail"
Cohesion: 0.12
Nodes (21): build, DownloadsScreen, _DownloadsTeaser, build, build, active, cancel, completed (+13 more)

### Community 44 - "Repositories Album"
Cohesion: 0.14
Nodes (13): popularAlbums, recommended, _albumFeed, AlbumRepository, _api, englishSongs, featuredPlaylists, getAlbum (+5 more)

### Community 45 - "Api Api"
Cohesion: 0.10
Nodes (20): ../../core/utils/responsive.dart, playerErrorProvider, activeIcon, _BottomNavButton, build, currentIndex, _goBranch, icon (+12 more)

### Community 46 - "Providers Recommendation"
Cohesion: 0.12
Nodes (16): auth_provider.dart, BecauseYouListened, didChangeAppLifecycleState, dispose, englishSongsProvider, fresh, hindiSongsProvider, newReleasesProvider (+8 more)

### Community 47 - "Download Download"
Cohesion: 0.14
Nodes (13): cancel, deleteFile, _dio, download, _downloadsDir, isActive, ProgressCallback2, _resolveUrl (+5 more)

### Community 48 - "Library Library"
Cohesion: 0.09
Nodes (23): count, downloadCount, emptyIcon, emptyMessage, favCount, _FollowedPodcasts, gradient, icon (+15 more)

### Community 49 - "Models Artist"
Cohesion: 0.14
Nodes (13): albums, banner, bio, fromJson, id, image, monthlyListeners, name (+5 more)

### Community 50 - "Utils Responsive"
Cohesion: 0.14
Nodes (13): package:flutter/widgets.dart, static const double, carouselCardWidth, desktopBreakpoint, DeviceType, gridColumns, isDesktop, isMobile (+5 more)

### Community 51 - "Podcasts Podcasts"
Cohesion: 0.18
Nodes (10): dart:io, package:file_picker/file_picker.dart, package:path/path.dart, _audioExtensions, LocalImportService, pickAndImport, pickDirectoryAndImport, _trackFromPath (+2 more)

### Community 52 - "Data Models"
Cohesion: 0.44
Nodes (13): Data Models (Track, Album, Artist, Playlist, Podcast, User, LyricsResult, LyricLine), Tolerant JSON Parsing (JsonUtils), Equatable, Album, Artist, LyricLine, Episode, Podcast (+5 more)

### Community 53 - "Community 53"
Cohesion: 0.06
Nodes (33): _asMap, _client, fromJson, importFromSpotify, importFromYTMusic, matched, name, _opts (+25 more)

### Community 54 - "Models Search"
Cohesion: 0.17
Nodes (11): album.dart, artist.dart, int get, albums, artists, fromJson, isEmpty, podcasts (+3 more)

### Community 55 - "Widgets Network"
Cohesion: 0.13
Nodes (21): _AlbumActions, _YourPlaylistsSection, build, _createPlaylist, _FavoritesTab, LibraryScreen, build, _confirmDelete (+13 more)

### Community 56 - "Models Lyrics"
Cohesion: 0.18
Nodes (10): bool get, lyric_line.dart, fromJson, hasPlain, hasSynced, isEmpty, LyricsResult, plain (+2 more)

### Community 57 - "Hive Persistence"
Cohesion: 0.12
Nodes (17): Album, album, _AlbumBody, albumId, _AlbumInfo, ../../core/utils/formatters.dart, createState, isSaved (+9 more)

### Community 58 - "Home Home"
Cohesion: 0.23
Nodes (9): _In_, _In_opt_, wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16(), vector, string (+1 more)

### Community 59 - "Widgets Glass"
Cohesion: 0.25
Nodes (14): Color?, dart:ui, EdgeInsetsGeometry, glass_container.dart, Widget?, blur, blurred, border (+6 more)

### Community 60 - "Providers Podcast"
Cohesion: 0.22
Nodes (10): dart:convert, box, cancel, isFollowing, podcastSpeedProvider, sleepTimerProvider, toggle, watch (+2 more)

### Community 61 - "Errors Exceptions"
Cohesion: 0.25
Nodes (10): AppException, CacheException, message, NetworkException, NotFoundException, ServerException, statusCode, toString (+2 more)

### Community 62 - "Repositories Download"
Cohesion: 0.11
Nodes (19): DownloadService, audioHandlerProvider, downloadRepositoryProvider, downloadServiceProvider, ../repositories/album_repository.dart, ../repositories/artist_repository.dart, all, cancel (+11 more)

### Community 63 - "Widgets State"
Cohesion: 0.20
Nodes (9): IconData, build, compact, EmptyView, ErrorView, icon, message, onRetry (+1 more)

### Community 64 - "Models User"
Cohesion: 0.13
Nodes (13): ../../core/utils/json_utils.dart, fromJson, text, time, displayName, email, fromJson, id (+5 more)

### Community 65 - "Podcasts Podcasts"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 66 - "Widgets Auth"
Cohesion: 0.20
Nodes (9): TextEditingController, TextInputType?, AuthField, build, controller, icon, keyboardType, label (+1 more)

### Community 67 - "Lib Main"
Cohesion: 0.22
Nodes (8): app.dart, ../../core/constants/app_constants.dart, audioHandler, main, setPreferredOrientations, package:audio_service/audio_service.dart, providers/core_providers.dart, ../services/audio/audio_player_handler.dart

### Community 68 - "Repositories Artist"
Cohesion: 0.11
Nodes (19): artist, _ArtistBody, artistId, _ArtistLoading, ArtistScreen, _BackButton, build, _CarouselSection (+11 more)

### Community 69 - "Community 69"
Cohesion: 0.14
Nodes (13): _build, _dio, getJson, getList, getMap, _mapError, postMap, raw (+5 more)

### Community 70 - "Community 70"
Cohesion: 0.32
Nodes (7): AlbumScreen, build, Mini Player on detail screens, ../../models/album.dart, albumProvider, watch, albumRepositoryProvider

### Community 71 - "Player Now"
Cohesion: 0.15
Nodes (16): _ActionBar, Queue Management (add/remove/reorder), build, NowPlayingScreen, _SeekBar, build, _EpisodeControls, playerProvider (+8 more)

### Community 72 - "Dio Api Client"
Cohesion: 0.09
Nodes (22): ApiClient, torrentSearch, Dio API Client (auth interceptor, per-request timeout), ../../models/podcast.dart, ../models/search_results.dart, _api, ArtistRepository, getArtist (+14 more)

### Community 73 - "Mini Player"
Cohesion: 0.40
Nodes (5): AuraAudioHandler, BaseAudioHandler, AuraAudioHandler (background audio, queue, reorder), QueueHandler, SeekHandler

### Community 74 - "Songs Table Schema"
Cohesion: 0.20
Nodes (9): Aura Music — Issue Triage & Fix Plan, Decision needed (Q2): backend or not?, Fix plan (prioritized), P0 — Correctness (breaks core UX), P1 — Features, P2 — Polish, Root-cause findings (verified in code + against the live JioSaavn API), Suggested order (+1 more)

### Community 75 - "Community 75"
Cohesion: 0.14
Nodes (13): double?, package:cached_network_image/cached_network_image.dart, build, circle, _decodeCacheWidth, dpr, height, icon (+5 more)

### Community 76 - "Repositories Podcast"
Cohesion: 0.19
Nodes (13): package:shimmer/shimmer.dart, AuraShimmer, build, CarouselShimmer, child, circle, height, itemCount (+5 more)

### Community 77 - "Utils Json"
Cohesion: 0.22
Nodes (8): boolVal, intOrNull, intVal, listOfMaps, numOrNull, pickImage, str, stripHtml

### Community 78 - "Lib App"
Cohesion: 0.20
Nodes (9): 🏗 Architecture, Aura Music 🎧, 🔌 Backend contract, ✨ Features, 🚀 Getting started, 📝 Notes, Platform setup, Streaming model (+1 more)

### Community 79 - "Providers Player"
Cohesion: 0.14
Nodes (13): _controller, createState, _debounce, dispose, _onChanged, podcast, _PodcastListTile, _query (+5 more)

### Community 80 - "Utils Formatters"
Cohesion: 0.29
Nodes (6): compactNumber, duration, fileSize, Formatters, fromMillis, greeting

### Community 81 - "Community 81"
Cohesion: 0.25
Nodes (11): recentSearchesProvider, searchQueryProvider, searchResultsProvider, trendingSearchesProvider, build, onChanged, _ResultsView, SearchScreen (+3 more)

### Community 82 - "Aura Background"
Cohesion: 0.28
Nodes (13): Hive Local Persistence (auth, playlists, favorites, recents, rememberMe), List, DownloadController, FavoritesController, SavedAlbumsController, SavedPlaylistsController, LocalTracksController, PlaylistsController (+5 more)

### Community 83 - "Queue Management"
Cohesion: 0.38
Nodes (7): LoginScreen, _LoginScreenState, Podcasts Screen, ConsumerState, ConsumerStatefulWidget, PodcastsScreen, _PodcastsScreenState

### Community 84 - "Community 84"
Cohesion: 0.25
Nodes (8): Mini Player (persistent, isolated progress bar), VoidCallback?, isBuffering, isPlaying, MiniPlayer, _MiniProgressBar, onTap, _PlayPauseButton

### Community 85 - "Community 85"
Cohesion: 0.20
Nodes (9): Aura Background (gradient blobs, no per-frame blur), GlassContainer (frosted glass, blurred flag for battery), AuraBackground, _Blob, build, child, color, intensity (+1 more)

### Community 86 - "Community 86"
Cohesion: 0.22
Nodes (8): dart:async, add, clear, link, query, remote, repo, results

### Community 87 - "Community 87"
Cohesion: 0.29
Nodes (6): section_header.dart, build, onSeeAll, padding, SectionHeader, title

### Community 88 - "Community 88"
Cohesion: 0.29
Nodes (4): RegisterGeneratedPlugins(), FlutterPluginRegistry, NSWindow, MainFlutterWindow

### Community 89 - "Community 89"
Cohesion: 0.29
Nodes (3): RunnerTests, RunnerTests, XCTestCase

### Community 90 - "Community 90"
Cohesion: 0.33
Nodes (5): handle_new_rx_page(), __lldb_init_module(), Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages., SBDebugger, SBFrame

### Community 91 - "Community 91"
Cohesion: 0.40
Nodes (4): images, info, author, version

### Community 92 - "Community 92"
Cohesion: 0.40
Nodes (4): images, info, author, version

### Community 93 - "Community 93"
Cohesion: 0.40
Nodes (4): images, info, author, version

### Community 94 - "Community 94"
Cohesion: 0.50
Nodes (3): Aura Music — Project Rules, Rule 1 — Use the knowledge graph, not file reads, to understand the codebase, Rule 2 — Be decisive; don't overthink or burn tokens

### Community 96 - "Community 96"
Cohesion: 0.50
Nodes (3): package:flutter_test/flutter_test.dart, package:music_stream/core/utils/formatters.dart, main

### Community 97 - "Community 97"
Cohesion: 0.50
Nodes (3): Expanding the ESLint configuration, React Compiler, React + Vite

### Community 101 - "Community 101"
Cohesion: 0.33
Nodes (6): state, SingleTickerProviderStateMixin, StatefulWidget, _LyricsSectionState, _PlayingBars, _PlayingBarsState

### Community 122 - "Community 122"
Cohesion: 0.67
Nodes (3): Static Artwork (rotating disk removed), Why static artwork: removed rotating vinyl, 60fps repaint drained battery/heated device, NowPlayingArtwork

## Knowledge Gaps
- **836 isolated node(s):** `allow`, `SBFrame`, `SBDebugger`, `flutter_export_environment.sh script`, `UIApplication` (+831 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_recentlyPlayed` connect `Home Discovery Feed` to `Constants App`, `Storage Hive`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **Why does `JsonUtils` connect `Data Models` to `Utils Json`?**
  _High betweenness centrality (0.013) - this node is a cross-community bridge._
- **Why does `RecentlyPlayedController` connect `Repositories History` to `Providers Recommendation`, `Aura Background`, `Player Now`?**
  _High betweenness centrality (0.010) - this node is a cross-community bridge._
- **What connects `allow`, `SBFrame`, `SBDebugger` to the rest of the system?**
  _845 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Services Jiosaavn` be split into smaller, more focused modules?**
  _Cohesion score 0.06431372549019608 - nodes in this community are weakly interconnected._
- **Should `Services Discovery` be split into smaller, more focused modules?**
  _Cohesion score 0.10666666666666667 - nodes in this community are weakly interconnected._
- **Should `Services Podcasts` be split into smaller, more focused modules?**
  _Cohesion score 0.13043478260869565 - nodes in this community are weakly interconnected._