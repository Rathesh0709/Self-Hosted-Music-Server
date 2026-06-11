import express from "express";
import { getPlaylist } from "../services/jiosaavn.js";

const router = express.Router();

/** GET /playlist/:id  (JioSaavn playlist id, with or without the jiosaavn: prefix) */
router.get("/:id", async (req, res) => {
  try {
    const id = req.params.id.replace(/^jiosaavn:/, "");
    const data = await getPlaylist(id);
    if (!data) return res.status(404).json({ error: "Playlist not found" });
    res.json(data);
  } catch (err) {
    console.error("[playlist]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
