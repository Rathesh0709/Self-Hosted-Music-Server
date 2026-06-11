import express from "express";

import { getPodcasts } from "../services/podcasts.js";
import { getPodcastUnified } from "../services/podcastService.js";
import { trendingShows } from "../services/jiosaavnPodcasts.js";

/**
 * Two routers:
 *   GET /podcasts      -> all shows (home feed): RSS catalog + JioSaavn shows
 *   GET /podcast/:id   -> one show with episodes (RSS or JioSaavn)
 *
 * They are mounted separately in server.js because the frontend uses both the
 * plural and singular paths.
 */

export const podcastsRouter = express.Router();
podcastsRouter.get("/", async (_req, res) => {
  try {
    const [rss, jio] = await Promise.all([
      getPodcasts().catch(() => []),
      trendingShows().catch(() => []),
    ]);
    const seen = new Set();
    const merged = [...rss, ...jio].filter((p) => {
      if (!p || seen.has(p.id)) return false;
      seen.add(p.id);
      return true;
    });
    res.json(merged);
  } catch (err) {
    console.error("[podcasts]", err.message);
    res.json([]);
  }
});

export const podcastRouter = express.Router();
podcastRouter.get("/:id", async (req, res) => {
  try {
    const podcast = await getPodcastUnified(req.params.id);
    if (!podcast) return res.status(404).json({ error: "Podcast not found" });
    res.json(podcast);
  } catch (err) {
    console.error("[podcast]", err.message);
    res.status(500).json({ error: err.message });
  }
});
