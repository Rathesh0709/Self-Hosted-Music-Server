import express from "express";

import { getArtist as mbArtist } from "../services/musicbrainz.js";
import { getArtist as saavnArtist } from "../services/jiosaavn.js";

const router = express.Router();

router.get("/:id", async (req, res) => {
  try {
    const id = req.params.id;
    let data;
    if (id.startsWith("jiosaavn:")) {
      data = await saavnArtist(id.slice("jiosaavn:".length));
    } else {
      data = await mbArtist(id);
    }
    if (!data) return res.status(404).json({ error: "Artist not found" });
    res.json(data);
  } catch (err) {
    console.error("[artist]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
