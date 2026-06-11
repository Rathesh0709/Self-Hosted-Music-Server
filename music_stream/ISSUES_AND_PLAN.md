# Aura Music — Issue Triage & Fix Plan

> Created from user feedback (7 issues). **No code written yet** — this is the plan.
> Read alongside `PROJECT_CONTEXT.md`.

---

## Root-cause findings (verified in code + against the live JioSaavn API)

| # | Issue | Root cause | File / evidence |
|---|---|---|---|
| 1 | Music files not downloading | (a) Per-track download works but lacks UI feedback; (b) **backend audio-caching deferred** | `services/download/download_service.dart` `_resolveUrl`; PROJECT_CONTEXT §6 |
| 2 | Make it backend-less | Possible for Android (Dart DES decrypt) but loses yt-dlp + breaks web (CORS) | analysis |
| 3 | Song doesn't advance | TrackTiles without a `queue` call `playTrack` → **single-item queue** | `shared/widgets/track_tile.dart:42-49` |
| 4 | Wrong "PLAYING FROM" | Shows `track.albumName`; dedup kept a compilation/playlist copy | `features/player/now_playing_screen.dart:94`; JioSaavn returns same song across many albums |
| 5 | Static home | Home is plain trending; no personalization | `features/home/home_screen.dart` |
| 6 | Album click errors (500/400) | `/album/:id` always hits MusicBrainz; `jiosaavn:` ids rejected | `routes/album.js`; `content.getAlbumDetails` works + has stream URLs |
| 7 | Wrong artist names | JioSaavn autocomplete returns junk artist entities (e.g. name="oorum blood") | `services/jiosaavn.js` `search()` |

---

## Decision needed (Q2): backend or not?

- **Option A — Keep thin backend (recommended).** Backend stays for: yt-dlp fallback, web/CORS proxy, future audio-cache, lyrics/album detail aggregation. App already fast (~150ms). Lowest risk; everything below works on Android **and** web.
- **Option B — Backend-less (Android-only).** Port JioSaavn calls + DES decrypt to Dart (`pointycastle`). Lose yt-dlp; web build needs a proxy anyway. More rewrite, less capability.

**Plan below assumes Option A.** (If you pick B later, the JioSaavn service logic ports 1:1 to Dart.)

---

## Fix plan (prioritized)

### P0 — Correctness (breaks core UX)

**6. Album / artist / playlist detail for JioSaavn ids** (backend)
- `routes/album.js`: if id starts with `jiosaavn:` → new `jiosaavn.getAlbum(saavnId)` via
  `content.getAlbumDetails` (id in `list[]`, map songs with stream URLs); else MusicBrainz.
- Same pattern for `routes/artist.js` (`artist.getArtistDetails`/`webapi.get`) and a new
  playlist route (`content.getPlaylistDetails`). Frontend album/artist screens already exist;
  just need correct data. Verified: `content.getAlbumDetails('67614199')` → songs + `encrypted_media_url`.

**3. Queue + auto-advance** (frontend)
- `track_tile.dart`: never fall back to single-track `playTrack`. If no `queue` is supplied,
  default the queue to the single track **but** also enable end-of-queue autoplay (radio).
- Ensure every list passes a `queue` (search/home/album already do; audit the rest).
- Add **queue autoplay/radio**: when the queue ends, fetch related songs (JioSaavn
  `getTrendingSongs` of the current artist or a "more like this") and append — Spotify-style.

**7. Junk artist results** (backend)
- In `jiosaavn.search()`, filter artists whose `name` equals the query or any returned song
  title (case-insensitive), and drop artists with no usable id. Optionally verify via a quick
  artist-has-songs check. Keeps real artists, removes song-named pages.

**4. "PLAYING FROM" + correct album** (both)
- Backend dedup (`searchAggregator.js` / `mapSong`): prefer the canonical album — when the same
  song appears multiple times, keep the entry whose album is a real album (not a playlist), e.g.
  the one with the highest `play_count` or a non-"playlist" `type`.
- Frontend: introduce a **playback context** (e.g. `PlaybackContext { label, type }`) set when a
  queue starts ("Search", album title, playlist name, "Made for you"). `now_playing_screen` shows
  that instead of `track.albumName`.

### P1 — Features

**5. Dynamic home (Spotify/Apple-style)** (both)
- New backend `GET /home/personalized?seedArtists=...&seedTracks=...` (or compute in-app from
  recently-played): sections like
  - "Recently played" (already local),
  - "Because you listened to {artist}" → JioSaavn songs by that artist / similar,
  - "More of {artist}", "Top {language} hits", "New releases",
  - "Made for you" mix from recently-played artists.
- Frontend `home_screen.dart`: render dynamic section list from recently-played seeds; refresh on
  return. Reuse existing `HorizontalSection`, `AlbumCard`, `_TrackArtCard`.

**1. Downloads** (both)
- Frontend: confirm the ⬇ flow, add progress/badge feedback; show downloaded state in Library.
- Backend (optional): implement **cache-on-play** — when `/api/play` resolves JioSaavn/yt-dlp,
  stream-and-save to `cache/audio`, record in `cache_entries`; next play hits the cache (<1s) and
  shows the CACHE badge. Wire the existing (currently dormant) cache table.

### P2 — Polish
- Lyrics: pass JioSaavn song id to `/api/lyrics` from the player (replace placeholder text in
  `lyrics_section.dart`).
- Source badge already added; show CACHE badge once caching lands.

---

## Suggested order
1. P0-6 (album/artist detail) — fixes the crash.
2. P0-3 (queue/auto-advance) — fixes "song won't move".
3. P0-7 + P0-4 (clean artists, correct album + PLAYING FROM).
4. P1-5 (dynamic home).
5. P1-1 (downloads + cache-on-play).
6. P2 (lyrics wiring, badges).

## Verification per fix
- Album: `curl /album/jiosaavn:<id>` → JSON with `tracks[]` carrying `streamUrl`; tap album in app.
- Queue: tap a song → next/prev work, auto-advances at end, radio continues after last.
- Artists: search "oorum blood" → no artist named "oorum blood".
- PLAYING FROM: shows context (e.g. "Search" / album / playlist), album shows "Currents".
- Home: shows personalized sections seeded by recently played.
- Downloads: ⬇ shows progress, file saved, plays offline; replay shows CACHE badge.
