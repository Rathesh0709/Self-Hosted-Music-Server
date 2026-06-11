# Self-Hosted Music Server — "Aura Music"

A self-hosted, Spotify-inspired **music & podcast streaming** stack. A **Node.js backend**
sources and streams audio (without using Spotify), and a **Flutter app ("Aura Music")**
provides the player UI.

## Architecture

### `music-backend/` — Node.js (Express) API + audio streaming
- **Audio sources (in priority order):** JioSaavn (primary) → yt-dlp / YouTube
  (fallback) → local cache.
- **Metadata:** JioSaavn → MusicBrainz.
- **Podcasts:** local RSS feeds → YouTube fallback.
- **Streaming:** HTTP range streaming (`range-parser`) so the client can seek.
- **Auth & utils:** `jsonwebtoken` + `bcryptjs`, `crypto-js`, `xml2js` (RSS parsing),
  `webtorrent`, `axios`.
- Runs on port **4000**, bound to `0.0.0.0` (designed to be reached over Tailscale).
- Entry point: `src/server.js` (`npm start` / `npm run dev`).

### `music_stream/` — Flutter app
- Spotify-style music + podcast player.
- **Stack:** Riverpod (state), go_router (navigation), just_audio + audio_service
  (playback), Hive (local storage).
- Runs as an Android app and Flutter web.
- See `music_stream/PROJECT_CONTEXT.md` and `ISSUES_AND_PLAN.md` for detailed status.

## Tech stack

- **Backend:** Node.js (ESM, JavaScript), Express 5, WebTorrent, JWT, MusicBrainz +
  JioSaavn integrations, yt-dlp fallback
- **Frontend:** Flutter / Dart — Riverpod, go_router, just_audio, audio_service, Hive

## Getting started

### Backend
```bash
cd music-backend
npm install
# create a .env with your config
npm start            # serves on http://0.0.0.0:4000
```

### Flutter app
```bash
cd music_stream
flutter pub get
flutter run
```
Configure the app to point at the backend's address (LAN / Tailscale IP, port 4000).

> ⚠️ For personal, self-hosted use. Respect the terms of service of any upstream audio
> source and only stream content you're permitted to.
