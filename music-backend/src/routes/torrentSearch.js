import express from "express";
import {
  findMusicTorrent,
  torrentResultToTrack,
} from "../services/torrentSearch.js";

const router = express.Router();

/**
 * GET /torrent/search?q=...
 *   -> [ Track, ... ]  (each carrying infoHash + fileIdx for /stream)
 *
 * Also accepts ?artist= & ?track= for backward compatibility.
 */
router.get("/", async (req, res) => {
  try {
    const { q, artist, track } = req.query;
    const query = (q || [artist, track].filter(Boolean).join(" ") || "")
      .toString()
      .trim();

    if (!query) {
      return res.status(400).json({ error: "Missing q (or artist/track)" });
    }

    const results = await findMusicTorrent(query);
    res.json(results.map(torrentResultToTrack));
  } catch (err) {
    console.error("[torrent/search]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
