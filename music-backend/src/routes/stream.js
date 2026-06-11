import express from "express";
import rangeParser from "range-parser";

import {
  addTorrent,
  pickFile,
  contentTypeFor,
} from "../services/torrentManager.js";
import { magnetFor, bareMagnet } from "../services/magnetCache.js";
import { powerManager } from "../power/powerManager.js";

const router = express.Router();

/**
 * GET /stream/:infoHash/:fileIdx
 *
 * Resolves the magnet for `infoHash` (from the search cache, else a bare magnet
 * built from the hash), joins the swarm, and streams the chosen file with HTTP
 * range support so the client can seek and start before the download finishes.
 */
router.get("/:infoHash/:fileIdx", async (req, res) => {
  const { infoHash } = req.params;
  const fileIdx = parseInt(req.params.fileIdx, 10);

  // Keep the PC awake while this torrent stream/download is in flight.
  const streamId = `${infoHash}/${fileIdx}/${Date.now()}`;
  powerManager.registerStreamActivity(streamId);
  res.on("close", () => powerManager.unregisterStreamActivity(streamId));

  try {
    const magnet = magnetFor(infoHash) || bareMagnet(infoHash);
    const torrent = await addTorrent(magnet);
    const file = pickFile(torrent, Number.isNaN(fileIdx) ? 0 : fileIdx);

    if (!file) {
      return res.status(404).send("No playable file in torrent");
    }

    res.setHeader("Accept-Ranges", "bytes");
    res.setHeader("Content-Type", contentTypeFor(file));

    const range = req.headers.range;
    if (range) {
      const parsed = rangeParser(file.length, range, { combine: true });
      if (parsed === -1 || parsed === -2 || parsed.length === 0) {
        return res.status(416).send("Requested Range Not Satisfiable");
      }
      const { start, end } = parsed[0];
      res.status(206);
      res.setHeader("Content-Range", `bytes ${start}-${end}/${file.length}`);
      res.setHeader("Content-Length", end - start + 1);

      const stream = file.createReadStream({ start, end });
      pipe(stream, res);
    } else {
      res.setHeader("Content-Length", file.length);
      pipe(file.createReadStream(), res);
    }
  } catch (err) {
    console.error("[stream]", err.message);
    if (!res.headersSent) res.status(500).send("Stream error: " + err.message);
  }
});

function pipe(stream, res) {
  stream.pipe(res);
  stream.on("error", (err) => {
    console.error("[stream] read error:", err.message);
    if (!res.headersSent) res.status(500).end();
  });
  res.on("close", () => stream.destroy());
}

export default router;
