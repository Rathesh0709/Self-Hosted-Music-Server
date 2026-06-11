import express from "express";
import { powerManager } from "../power/powerManager.js";
import { wakeManager } from "../power/wakeManager.js";

const router = express.Router();

/** GET /api/power/status — activity snapshot (also used by the peer backend). */
router.get("/status", (_req, res) => {
  const status = powerManager.getStatus();
  res.json({
    online: wakeManager.isOnline(),
    uptime: wakeManager.getServerUptime(),
    activeStreams: status.activeStreams,
    activeDownloads: status.activeDownloads,
    idleMinutes: status.idleMinutes,
    wakeTimestamp: status.wakeTimestamp,
    minAwakeRemainingMinutes: status.minAwakeRemainingMinutes,
  });
});

/** POST/GET /api/power/wake — reset the sleep guard once the PC is awake. */
const wake = (_req, res) => {
  powerManager.recordWake();
  res.json({ success: true, message: "Wake recorded, guard active 30 minutes" });
};
router.post("/wake", wake);
router.get("/wake", wake);

/** POST /api/power/sleep — manual suspend (bypasses the idle timer). */
router.post("/sleep", async (_req, res) => {
  try {
    await powerManager.executeSleep();
    res.json({ success: true, message: "Sleep initiated" });
  } catch {
    res.status(500).json({ success: false, error: "Failed to initiate sleep" });
  }
});

export default router;
