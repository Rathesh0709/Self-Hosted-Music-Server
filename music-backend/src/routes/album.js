import express from "express";

import { getAlbum as mbAlbum } from "../services/musicbrainz.js";
import { getAlbum as saavnAlbum } from "../services/jiosaavn.js";

const router = express.Router();

router.get("/:id", async (req, res) => {
  try {
    const id = req.params.id;
    let data;
    if (id.startsWith("jiosaavn:")) {
      data = await saavnAlbum(id.slice("jiosaavn:".length));
    } else {
      data = await mbAlbum(id);
    }
    if (!data) return res.status(404).json({ error: "Album not found" });
    res.json(data);
  } catch (err) {
    console.error("[album]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
