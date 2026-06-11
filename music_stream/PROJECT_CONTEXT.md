# Aura Music — Project Context & Status

> Handoff doc for future sessions. Describes the architecture, what is **done**,
> what is **pending**, environment gotchas, and how to run everything.
> Last updated after the "hybrid audio architecture" work.

---

## 1. Overview

Aura Music is a Spotify-inspired **music + podcast streaming app**.

- **Frontend:** Flutter app at `D:\music_stream` (Riverpod + go_router + just_audio +
  audio_service + Hive). Runs as an **Android app** and **Flutter web**, accessed over
  Tailscale.
- **Backend:** Node.js (ESM, **JavaScript** — not TypeScript) at `D:\music-backend`,
  port **4000**, bound to `0.0.0.0`, reached at **`http://100.116.171.83:4000`** (Tailscale).

**Core principle:** Spotify is *not* used. Audio comes from **JioSaavn (primary)** →
**yt-dlp/YouTube (fallback)** → **local cache**. Metadata is **JioSaavn → MusicBrainz**.
Podcasts are **local RSS → YouTube fallback**.

---

## 2. Backend (`D:\music-backend`)

### 2.1 Runtime / deps
- Node **v24** (uses built-in `node:sqlite` — no native better-sqlite3 build).
- Key deps: `express`, `cors`, `axios`, `dotenv`, `crypto-js` (DES decrypt),
  `xml2js` (RSS), `jsonwebtoken` + `bcryptjs` (auth), `webtorrent` + `range-parser`
  (legacy torrent path, still present), `musicbrainz` via axios.
- yt-dlp is invoked as **`python -m yt_dlp`** (no standalone `yt-dlp.exe` on PATH).
  Override with env `YT_DLP_PATH` (binary) or `PYTHON_PATH`.
- `.env`: `PORT=4000`, `PROWLARR_URL`, `PROWLARR_API_KEY`, `JWT_SECRET`.

### 2.2 Services (`src/services/`, each isolated)
| Service | Responsibility |
|---|---|
| `jiosaavn.js` | **Primary** metadata + audio + lyrics + trending. Public JioSaavn API. |
| `youtube.js` | yt-dlp fallback (`python -m yt_dlp`): bestaudio, retries, 8s timeout, in-mem cache; `searchVideos` for podcast fallback. |
| `resolver.js` | `resolvePlayback({id,artist,title})` = cache → JioSaavn → yt-dlp; logs source+latency; records play_history. |
| `searchAggregator.js` | `unifiedSearch(q)` = JioSaavn songs (w/ stream URLs) + autocomplete albums/artists, MusicBrainz fallback, dedup. |
| `cache.js` | SQLite-backed song metadata, audio-file cache bookkeeping, play history. Dirs `cache/audio`, `cache/artwork`. |
| `discovery.js` | Home feeds from JioSaavn trending (tamil+hindi+english), disk-cached. |
| `discoveryCache.js` | In-memory + `data/discovery.json` cache for discovery feeds. |
| `podcasts.js` | Parses `rss/*` feeds into Podcast/Episode objects (enclosure MP3 = `streamUrl`). |
| `podcastService.js` | Unified podcast: RSS first, YouTube fallback. |
| `auth.js` | File-based users (`data/users.json`), bcrypt + JWT. |
| `library.js` | MusicBrainz search (fallback metadata), deduped. |
| `musicbrainz.js`, `mbClient.js`, `coverart.js`, `shape.js` | MusicBrainz detail + throttled client + Cover Art Archive + shape mappers. |
| `torrentManager.js`, `torrentSearch.js`, `prowlarr.js`, `magnetCache.js` | **Legacy** torrent path (still mounted; superseded by JioSaavn for music). |

### 2.3 JioSaavn details (important)
- Base: `https://www.jiosaavn.com/api.php` with `_format=json&api_version=4&ctx=web6dot0`.
- Useful `__call`s: `search.getResults` (songs, **has `more_info.encrypted_media_url`**),
  `autocomplete.get` (albums/artists/playlists), `song.getDetails`, `lyrics.getLyrics`,
  `content.getTrending` (entity_type song/album, entity_language), `content.getFeaturedPlaylists`.
- **Media URL decryption (the gotcha):** URLs are **DES-ECB** encrypted. Node's OpenSSL 3
  rejects legacy DES (`digital envelope routines::unsupported`), so decryption uses
  **`crypto-js`** with key `38346591`. Decrypted URL ends `_96.mp4` → swap to `_320.mp4`.
  Result is a direct `https://aac.saavncdn.com/...` URL that supports HTTP range.
- Song id convention in our app: **`jiosaavn:<saavnId>`**. Artist extraction: prefer the
  first **non-empty** `artistMap` list (empty arrays are truthy — must check `.length`).

### 2.4 SQLite (`src/db/database.js`)
- `node:sqlite` `DatabaseSync`, file `data/aura.db`, WAL mode. **Self-migrates on import**
  (so importers can prepare statements safely — do not move migration after imports).
- Tables: `songs, artists, albums, podcasts, episodes, play_history, cache_entries`.

### 2.5 HTTP API (mounted in `src/server.js`)
**New unified API (spec):**
- `GET /api/search?q=` → `{ songs, albums, artists, playlists, podcasts }`
- `GET /api/play?id=&artist=&title=` → `{ streamUrl, source, latencyMs }` (cache→JioSaavn→yt-dlp)
- `GET /api/lyrics?id=` → `{ plain, snippet, synced }` (synced currently null)
- `GET /api/podcasts/search?q=` → `[Podcast]`
- `GET /api/podcasts/:id` → `Podcast` with `episodes[]`

**Legacy routes (the Flutter app currently uses these):**
- `GET /search?q=` → `{ artists, albums, tracks, playlists, podcasts }` (tracks = JioSaavn songs w/ streamUrl)
- `GET /play?id=&artist=&title=` (or `?q=`) → **302 redirect** to the resolved stream
- `GET /artist/:id`, `GET /album/:id` (MusicBrainz detail)
- `GET /home`, `/popular/albums`, `/new-releases`, `/trending/artists`, `/recommended`,
  `/playlists/featured`, `/search/trending` (discovery; JioSaavn-backed, cached)
- `GET /podcasts`, `GET /podcast/:id` (RSS)
- `GET /stream/:infoHash/:fileIdx` (legacy torrent streaming, range support)
- `POST /auth/register`, `POST /auth/login`, `GET /auth/me`
- `GET /health`, static `GET /cache/...`

### 2.6 Stability
- `process.on('uncaughtException'/'unhandledRejection')` guard in `server.js` — WebTorrent
  throws internal `null 'reserve'` errors mid-stream that previously **crashed the server**.
- Discovery + podcasts warm/cache on boot; `data/discovery.json` is regenerated if deleted.

### 2.7 Verified latencies
- `/api/play` (JioSaavn): **~150 ms**. Search: **~400 ms**. yt-dlp fallback: **~3.5 s**.
  JioSaavn CDN serves 320kbps MP4 with HTTP 206 range.

---

## 3. Frontend (`D:\music_stream`)

### 3.1 Config
- `lib/core/constants/app_constants.dart`: `baseUrl` default
  `http://100.116.171.83:4000` (override `--dart-define=AURA_API=...`).
  `connectTimeout` 10s, `receiveTimeout` 60s.
- Hive boxes: downloads, favorites, recentlyPlayed, recentSearches, settings,
  followedPodcasts, **auth**, **playlists**, **localTracks**.

### 3.2 Key flows
- **Auth:** `auth_repository.dart` + `auth_provider.dart`; login/register screens;
  router redirect gates the app; token persisted in Hive, attached via Dio interceptor;
  profile shows real user + logout.
- **Playback:** `services/audio/audio_player_handler.dart` `_resolveUri`: local download →
  `streamUrl` → torrent `/stream/:infoHash/:fileIdx` → fallback `/play?artist=&title=`.
  Because JioSaavn search/home results embed `streamUrl`, tapping a song plays **instantly**.
  Playback errors surface a snackbar (via `playerErrorProvider` → `MainShell`).
- **Source badge:** `Track.source` ('jiosaavn'|'youtube'|'cache') → `shared/widgets/source_badge.dart`
  shown on track rows (SAAVN/YT/CACHE).
- **Playlists (local):** `providers/playlist_provider.dart`, `features/playlists/` (detail
  screen + add-to-playlist sheet from the `+` on track rows), route `/playlist/:id`.
- **Local import:** `services/local_import_service.dart` + `providers/local_tracks_provider.dart`;
  Import button in Library header; files referenced in place; played via `file://`.
- **Library screen** rewritten to plain `Column + TabBar` (fixed a `SliverGeometry` crash);
  tabs: Playlists / Favorites / Downloads / Recent / Podcasts.
- **Podcasts:** `features/podcasts/` list + detail screen; episodes play via enclosure URL.

### 3.3 Performance fix
- `shared/widgets/aura_background.dart`: **removed the full-screen 90px `BackdropFilter`
  blur** that ran every frame behind every screen (caused heavy frame drops / "Davey"
  warnings). Now cheap radial-gradient glow + `RepaintBoundary`.

---

## 4. Environment / toolchain gotchas (READ BEFORE CHANGING DEPS)

- **Android toolchain is bleeding-edge:** AGP 9.0.1, Kotlin 2.3.20, Gradle 9.1.
- `android/gradle.properties` must keep **`android.builtInKotlin=false`** — core audio
  plugins (audio_service, just_audio) apply the standalone Kotlin plugin and need it `false`.
- **`file_picker` pinned to `>=10.3.9 <11.0.0`** (10.3.10). v11+ assumes built-in Kotlin
  and won't compile here. Its API is the instance form `FilePicker.platform.pickFiles(...)`.
- `android/gradle.properties` also sets **`kotlin.incremental=false`** (Windows cache-close
  bug otherwise).
- Backend: Node 24 needed for `node:sqlite`. JioSaavn decrypt needs `crypto-js` (not Node crypto).

---

## 5. How to run

```bash
# Backend (start FIRST so the app's startup requests succeed)
cd D:\music-backend
npm install
npm start            # http://0.0.0.0:4000 ; yt-dlp via "python -m yt_dlp"

# App
cd D:\music_stream
flutter pub get
flutter run                 # Android device on the tailnet
flutter run -d chrome       # web
```

Quick backend checks:
```
curl "http://localhost:4000/api/search?q=oorum blood"
curl "http://localhost:4000/api/play?artist=Anirudh&title=Dheema"
curl "http://localhost:4000/api/lyrics?id=<saavnId>"
curl http://localhost:4000/popular/albums
```

---

## 6. Status

### Done & verified
- JioSaavn metadata + **direct-URL audio** (instant Tamil/Indian playback, no torrents).
- Unified `/api/search`, `/api/play` (cache→JioSaavn→yt-dlp), `/api/lyrics`.
- MusicBrainz fallback; yt-dlp fallback (`python -m yt_dlp`).
- SQLite cache + play history; `cache/audio` + `cache/artwork`; `/cache` static serving.
- JioSaavn-powered home feeds (cached); legacy `/search` returns instant-play tracks.
- Auth (JWT), playlists (local), local import, podcasts (RSS), source badges.
- Perf: removed per-frame backdrop blur; server crash guard.
- `flutter analyze` clean (only pre-existing style infos); debug APK builds.

### Pending / intentionally deferred
- **Spotify metadata** — skipped (no credentials). Designed to slot behind the metadata
  interface later.
- **TypeScript migration** — chosen to stay in JS.
- **Audio file download-caching** — cache table + dirs wired; on-play download not enabled.
- **Synced/timed lyrics** — only plain lyrics from JioSaavn (`synced` is null).
- **Dedicated Songs/Albums/Artists search tabs** — search shows categorized sections instead.
- **JioSaavn-native podcasts** — using RSS + YouTube fallback (JioSaavn show API is unstable).

### Known limitations
- yt-dlp YouTube URLs are time-limited (googlevideo); may need proxying if IP-locking bites.
- Legacy torrent path depends on a running Prowlarr + seeders; superseded by JioSaavn for music.
- JioSaavn/yt-dlp are unofficial/gray-area — personal-use context.

---

## 7. Related memory files (`.claude/projects/D--music-stream/memory/`)
- `hybrid-audio-architecture.md` — condensed version of §2.
- `android-agp9-kotlin-plugin-split.md` — the toolchain constraints in §4.
