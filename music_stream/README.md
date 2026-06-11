# Aura Music 🎧

A premium, Spotify-inspired **music & podcast streaming** app built with Flutter.
Dark AMOLED theme, purple→blue gradient accents, glassmorphism, hero animations,
background audio, and full offline support.

> Connects to your own backend. **No mock data** — repositories and API services
> are wired and ready for integration.

---

## ✨ Features

| Area | Highlights |
| --- | --- |
| **Home** | Greeting header, quick picks, recently played, continue listening, popular albums, trending artists, recommendations, new releases, featured playlists, downloads — all lazy-loaded carousels |
| **Search** | Debounced queries, recent + trending searches, results grouped by Artists / Songs / Albums / Podcasts |
| **Artist** | Banner with scrim, monthly listeners, floating play button, popular tracks, albums, singles, "fans also like" |
| **Album** | Large hero artwork, track list with numbers + duration, play / shuffle / download all |
| **Now Playing** | Rotating vinyl artwork, marquee title, seek bar, shuffle/repeat, queue sheet, lyrics placeholder, download |
| **Mini Player** | Persistent glass player above the nav with live progress |
| **Podcasts** | Home feed, inline search, show detail, episode list, follow, playback speed, sleep timer |
| **Downloads** | Download manager, progress, queue, storage used, swipe-to-delete, offline playback |
| **Library** | Favorites, downloads, recently played, followed podcasts (tabbed) |
| **Profile** | Listening stats, downloads, settings, theme, cache management |

Responsive across **phone / tablet / desktop** (bottom nav ↔ navigation rail).

---

## 🏗 Architecture

Feature-first, layered, with Riverpod for state and GoRouter for navigation.

```
lib/
├── core/                 # theme, colors, constants, utils, errors, responsive
├── models/               # Track, Album, Artist, Podcast, Playlist, SearchResults, DownloadItem
├── services/
│   ├── api/              # ApiClient (Dio) + ApiEndpoints
│   ├── audio/            # AuraAudioHandler (just_audio + audio_service)
│   ├── storage/          # HiveService (favorites, recents, downloads, settings)
│   └── download/         # DownloadService (file IO + progress)
├── repositories/         # Search / Artist / Album / Podcast / Download repositories
├── providers/            # player, search, artist, album, podcast, download, recommendation, library
├── router/               # GoRouter config (StatefulShellRoute + bottom nav) + routes
├── shared/widgets/       # cards, mini player, glass, shimmer, artwork, state views…
├── features/
│   ├── home/  search/  artist/  album/  player/
│   ├── podcasts/  downloads/  library/  profile/  shell/
├── app.dart              # MaterialApp.router + theme
└── main.dart             # bootstrap: Hive + AudioService + ProviderScope
```

**Data flow:** `Screen → Provider (Riverpod) → Repository → ApiClient/Hive → Backend/Disk`

---

## 🔌 Backend contract

Set your server URL in `lib/core/constants/app_constants.dart` (or via
`--dart-define=AURA_API=https://your-server`). Default is `http://10.0.2.2:8080`
(the Android-emulator alias for `localhost`).

Required endpoints:

```
GET /search?q=<query>            → { tracks, artists, albums, podcasts }  (or { results: [...] })
GET /artist/:id                  → { id, name, image, banner, monthlyListeners, popularTracks, albums, ... }
GET /album/:id                   → { id, title, artist, image, year, tracks: [...] }
GET /torrent/search?q=<query>    → [ { title, artist, infoHash, fileIdx, ... } ]
GET /stream/:infoHash/:fileIdx   → audio byte stream (used for playback + download)
```

Optional discovery endpoints (degrade gracefully to empty lists if absent):
`/home`, `/trending/artists`, `/popular/albums`, `/new-releases`, `/recommended`,
`/playlists/featured`, `/podcasts`, `/podcast/:id`, `/search/trending`.

The JSON parsing is **tolerant**: numbers-as-strings, `duration` in seconds or
`durationMs`, and several image key names (`image` / `cover` / `artwork` /
`thumbnail` / `picture`) are all handled.

### Streaming model
A `Track` resolves its playback source in priority order:
1. A completed local download (offline).
2. `streamUrl` if provided.
3. `/stream/:infoHash/:fileIdx` built from `infoHash` + `fileIdx`.

---

## 🚀 Getting started

```bash
flutter pub get
flutter run --dart-define=AURA_API=http://YOUR_BACKEND:PORT
```

### Platform setup

**Android** — background audio + downloads. In `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
```
Inside `<application>`:
```xml
<service android:name="com.ryanheise.audioservice.AudioService"
    android:foregroundServiceType="mediaPlayback" android:exported="true">
  <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
</service>
<receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
  <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
</receiver>
```
Set the launcher activity to extend `AudioServiceActivity`, and `minSdkVersion 23`.
For cleartext HTTP during local dev, add `android:usesCleartextTraffic="true"`.

**iOS** — in `ios/Runner/Info.plist` add `UIBackgroundModes` → `audio`, and enable
**Background Modes → Audio** + **Audio, AirPlay, and Picture in Picture** in Xcode.

---

## 🧩 Tech stack

`flutter_riverpod` · `go_router` · `dio` · `cached_network_image` ·
`just_audio` + `audio_service` + `audio_session` · `hive` · `path_provider` ·
`google_fonts` · `flutter_animate` · `shimmer` · `palette_generator` · `marquee`

---

## 📝 Notes

- Local persistence uses plain JSON maps in Hive — **no codegen required**, the
  project runs as-is after `flutter pub get`.
- Lyrics and "monthly listeners" render whatever the backend supplies; the lyrics
  panel is a ready-to-wire placeholder.
