import express from "express";

import { importSpotifyPlaylist } from "../services/spotifyImport.js";
import { importYtMusicPlaylist } from "../services/ytMusicImport.js";
import { matchTracks } from "../services/playlistMatcher.js";

const router = express.Router();

/** POST /api/import/spotify { url } -> { name, description, tracks, matched, total } */
router.post("/spotify", async (req, res) => {
  try {
    const url = (req.body?.url || "").toString().trim();
    if (!url) return res.status(400).json({ error: "Missing url" });

    const playlist = await importSpotifyPlaylist(url);
    const { tracks, matched, total } = await matchTracks(playlist.tracks);
    res.json({
      name: playlist.name,
      description: playlist.description,
      tracks,
      matched,
      total,
    });
  } catch (err) {
    console.error("[api/import/spotify]", err.message);
    res.status(500).json({ error: err.message });
  }
});

/** POST /api/import/ytmusic { url } -> { name, tracks, matched, total } */
router.post("/ytmusic", async (req, res) => {
  try {
    const url = (req.body?.url || "").toString().trim();
    if (!url) return res.status(400).json({ error: "Missing url" });

    const playlist = await importYtMusicPlaylist(url);
    const { tracks, matched, total } = await matchTracks(playlist.tracks);
    res.json({ name: playlist.name, tracks, matched, total });
  } catch (err) {
    console.error("[api/import/ytmusic]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
