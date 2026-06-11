/** Tiny helper mirroring the movie backend's wake manager. */
class WakeManager {
  getServerUptime() {
    return process.uptime();
  }

  isOnline() {
    return true; // if this runs, the server is online
  }
}

export const wakeManager = new WakeManager();
