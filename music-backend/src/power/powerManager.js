import "dotenv/config";
import fs from "fs";
import path from "path";
import { exec } from "child_process";
import axios from "axios";

/**
 * Idle power manager for the music backend.
 *
 * Mirrors the movie backend's power manager: when there are no active streams
 * or downloads and no requests for IDLE_TIMEOUT_MINUTES, the PC is suspended to
 * save power. Both backends run on the SAME machine, so before sleeping we
 * cross-check the peer backend (the movie server) — the PC only sleeps when
 * BOTH backends are idle.
 *
 * The PC is woken again via Wake-on-LAN (an always-on agent the app calls); on
 * boot/wake a MIN_AWAKE guard keeps the machine up long enough to avoid an
 * immediate sleep→wake→sleep loop.
 */
class PowerManager {
  constructor() {
    this.activeStreams = new Set();
    this.activeDownloads = new Set();
    this.lastActivityTimestamp = Date.now();

    this.IDLE_TIMEOUT_MINUTES = Number(process.env.IDLE_TIMEOUT_MINUTES) || 30;
    this.CHECK_INTERVAL_MS = 60000; // check every minute

    // Minimum time awake after boot/wake before we may sleep again — prevents
    // the sleep→wake→sleep restart loop.
    this.MIN_AWAKE_DURATION_MS = 30 * 60 * 1000;
    this.wakeTimestamp = Date.now();

    // Peer backend power endpoint (movie server). Only sleep when it's idle too.
    this.PEER_POWER_URL =
      process.env.PEER_POWER_URL || "http://localhost:3000/api/power";

    const dataDir = path.resolve(process.cwd(), "data");
    if (!fs.existsSync(dataDir)) fs.mkdirSync(dataDir, { recursive: true });
    this.STATE_FILE = path.join(dataDir, "power-state.json");

    this.sleepInterval = setInterval(
      () => this.checkIdle(),
      this.CHECK_INTERVAL_MS
    );

    console.log(
      `[POWER] Initialized. Min awake: ${this.MIN_AWAKE_DURATION_MS / 60000} min, ` +
        `idle timeout: ${this.IDLE_TIMEOUT_MINUTES} min, peer: ${this.PEER_POWER_URL}`
    );
  }

  /** Reset the guard after a Wake-on-LAN wake (or manual /wake call). */
  recordWake() {
    this.wakeTimestamp = Date.now();
    this.lastActivityTimestamp = Date.now();
    console.log("[POWER] Wake recorded. Sleep guard active for 30 minutes.");
  }

  registerStreamActivity(streamId) {
    this.activeStreams.add(streamId);
    this.recordUserActivity();
  }

  unregisterStreamActivity(streamId) {
    this.activeStreams.delete(streamId);
    this.recordUserActivity();
  }

  registerDownloadActivity(id) {
    this.activeDownloads.add(id);
    this.recordUserActivity();
  }

  unregisterDownloadActivity(id) {
    this.activeDownloads.delete(id);
    this.recordUserActivity();
  }

  recordUserActivity() {
    this.lastActivityTimestamp = Date.now();
  }

  getStatus() {
    const now = Date.now();
    const minAwakeRemainingMs = Math.max(
      0,
      this.MIN_AWAKE_DURATION_MS - (now - this.wakeTimestamp)
    );
    return {
      activeStreams: this.activeStreams.size,
      activeDownloads: this.activeDownloads.size,
      idleMinutes: Math.floor((now - this.lastActivityTimestamp) / 60000),
      wakeTimestamp: this.wakeTimestamp,
      minAwakeRemainingMinutes: Math.ceil(minAwakeRemainingMs / 60000),
    };
  }

  /**
   * Returns true if the peer backend is busy (active streams/downloads or not
   * yet idle). Unreachable peer → treated as not busy (its process/PC is down,
   * so it isn't streaming).
   */
  async peerBusy() {
    if (!this.PEER_POWER_URL) return false;
    try {
      const { data } = await axios.get(`${this.PEER_POWER_URL}/status`, {
        timeout: 4000,
      });
      const active =
        (data.activeStreams || 0) > 0 || (data.activeDownloads || 0) > 0;
      const peerIdle = (data.idleMinutes ?? 0) >= this.IDLE_TIMEOUT_MINUTES;
      return active || !peerIdle;
    } catch {
      return false; // peer unreachable → not busy
    }
  }

  async checkIdle() {
    // Guard 1: our own active streams/downloads.
    if (this.activeStreams.size > 0 || this.activeDownloads.size > 0) return;

    // Guard 2: minimum awake window after boot/wake.
    if (Date.now() - this.wakeTimestamp < this.MIN_AWAKE_DURATION_MS) return;

    // Guard 3: idle long enough.
    const idleMinutes = Math.floor(
      (Date.now() - this.lastActivityTimestamp) / 60000
    );
    if (idleMinutes < this.IDLE_TIMEOUT_MINUTES) return;

    // Guard 4: the peer backend must also be idle (shared PC).
    if (await this.peerBusy()) {
      console.log("[POWER] Idle, but peer backend is busy — staying awake.");
      return;
    }

    this.executeSleep();
  }

  async executeSleep() {
    console.log("[POWER] Both backends idle — suspending PC.");
    try {
      this.saveState();
    } catch (e) {
      console.warn("[POWER] saveState failed:", e.message);
    }
    // Windows suspend. Requires the process to have rights to suspend.
    exec("rundll32.exe powrprof.dll,SetSuspendState 0,1,0", (err) => {
      if (err) console.error("[POWER] Failed to sleep:", err.message);
    });
  }

  saveState() {
    const state = {
      activeStreams: this.activeStreams.size,
      activeDownloads: this.activeDownloads.size,
      timestamp: Date.now(),
    };
    fs.writeFileSync(this.STATE_FILE, JSON.stringify(state, null, 2));
  }
}

export const powerManager = new PowerManager();
