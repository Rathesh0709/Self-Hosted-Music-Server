import express from "express";
import { resolvePlayback } from "../services/resolver.js";

const router = express.Router();

/**
 * GET /play?id=&artist=&title=   (or ?q=)
 *
 * Resolves audio via cache -> JioSaavn -> yt-dlp and 302-redirects to the
 * stream so the client plays from a stable URL with range support. Used by the
 * app's audio handler fallback for tracks without an embedded stream URL.
 */
router.get("/", async (req, res) => {
  try {
    const id = (req.query.id || "").toString().trim() || undefined;
    let artist = (req.query.artist || "").toString().trim();
    let title = (req.query.title || "").toString().trim();
    const q = (req.query.q || "").toString().trim();

    // Allow a single combined q="artist title" too.
    if (!title && q) title = q;

    if (!id && !title) {
      return res.status(400).send("Missing id or title");
    }

    const result = await resolvePlayback({ id, artist, title });
    if (!result) return res.status(404).send("No audio source found");

    if (result.source === "cache" && result.cacheFile) {
      const base = `${req.protocol}://${req.get("host")}`;
      const name = result.cacheFile.split(/[\\/]/).pop();
      return res.redirect(302, `${base}/cache/audio/${name}`);
    }
    return res.redirect(302, result.streamUrl);
  } catch (err) {
    console.error("[play]", err.message);
    res.status(500).send("Resolve error");
  }
});

export default router;
