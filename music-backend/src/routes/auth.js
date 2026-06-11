import express from "express";

import {
  registerUser,
  loginUser,
  requireAuth,
} from "../services/auth.js";

const router = express.Router();

router.post("/register", async (req, res) => {
  try {
    const result = await registerUser(req.body || {});
    res.status(201).json(result);
  } catch (err) {
    res.status(err.status || 500).json({ error: err.message });
  }
});

router.post("/login", async (req, res) => {
  try {
    const result = await loginUser(req.body || {});
    res.json(result);
  } catch (err) {
    res.status(err.status || 500).json({ error: err.message });
  }
});

router.get("/me", requireAuth, (req, res) => {
  res.json(req.user);
});

export default router;
