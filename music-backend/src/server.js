import "dotenv/config";
import express from "express";
import cors from "cors";

// WebTorrent occasionally throws from its internal swarm/wire handling (e.g.
// "Cannot read properties of null (reading 'reserve')" when a peer message
// arrives after a stream is torn down). These are not fatal to the server, so
// keep the process alive instead of letting one bad peer crash streaming.
process.on("uncaughtException", (err) => {
  console.error("[uncaughtException]", err?.message || err);
});
process.on("unhandledRejection", (reason) => {
  console.error("[unhandledRejection]", reason?.message || reason);
});

import authRouter from "./routes/auth.js";
import apiRouter from "./routes/api.js";
import searchRouter from "./routes/search.js";
import artistRouter from "./routes/artist.js";
import albumRouter from "./routes/album.js";
import streamRouter from "./routes/stream.js";
import playRouter from "./routes/play.js";
import torrentSearchRouter from "./routes/torrentSearch.js";
import playlistRouter from "./routes/playlist.js";
import importRouter from "./routes/import.js";
import powerRouter from "./routes/power.js";
import { podcastsRouter, podcastRouter } from "./routes/podcasts.js";
import {
  popularAlbumsRouter,
  newReleasesRouter,
  recommendedRouter,
  hindiSongsRouter,
  englishSongsRouter,
  trendingRouter,
  featuredPlaylistsRouter,
  searchTrendingRouter,
  homeRouter,
} from "./routes/discovery.js";
import { loadPodcasts } from "./services/podcasts.js";
import { loadDiscoveryCache } from "./services/discoveryCache.js";
import { warmDiscovery } from "./services/discovery.js";
import { powerManager } from "./power/powerManager.js";
import { activityTracker } from "./middleware/activityMiddleware.js";
import "./db/database.js"; // opens + migrates the SQLite database on import
import "./services/cache.js"; // ensures cache dirs exist
import path from "path";
import { fileURLToPath } from "url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const app = express();

// Middleware first (CORS open for the Android app + Flutter web client).
app.use(cors());
app.use(express.json());

// Reset the idle-sleep timer on every request.
app.use(activityTracker(powerManager));

// Serve cached audio/artwork files.
app.use("/cache", express.static(path.resolve(__dirname, "../cache")));

// Unified hybrid API (JioSaavn + MusicBrainz + yt-dlp).
app.use("/api", apiRouter);

// Power management (idle sleep + wake), also queried by the movie backend.
app.use("/api/power", powerRouter);

// Playlist import (Spotify / YouTube Music -> matched JioSaavn tracks).
app.use("/api/import", importRouter);

// Auth
app.use("/auth", authRouter);

// Search must register the /search/trending sub-route before the catch-all.
app.use("/search/trending", searchTrendingRouter);
app.use("/search", searchRouter);

// Catalog
app.use("/artist", artistRouter);
app.use("/album", albumRouter);
app.use("/playlist", playlistRouter);

// Streaming + torrents
app.use("/stream", streamRouter);
app.use("/play", playRouter);
app.use("/torrent/search", torrentSearchRouter);

// Discovery / home feeds
app.use("/home", homeRouter);
app.use("/popular/albums", popularAlbumsRouter);
app.use("/new-releases", newReleasesRouter);
app.use("/recommended", recommendedRouter);
app.use("/songs/hindi", hindiSongsRouter);
app.use("/songs/english", englishSongsRouter);
app.use("/trending", trendingRouter);
app.use("/playlists", featuredPlaylistsRouter);

// Podcasts
app.use("/podcasts", podcastsRouter);
app.use("/podcast", podcastRouter);

app.get("/health", (_req, res) => res.json({ status: "ok" }));

const PORT = process.env.PORT || 4000;

// Load caches, then listen on all interfaces (reachable via tailscale).
loadDiscoveryCache();
loadPodcasts().finally(() => {
  app.listen(PORT, "0.0.0.0", () => {
    console.log(`Server running on http://0.0.0.0:${PORT}`);
    // Refresh discovery in the background; served from cache meanwhile.
    warmDiscovery().catch((err) =>
      console.error("[discovery] warm error:", err.message)
    );
  });
});
