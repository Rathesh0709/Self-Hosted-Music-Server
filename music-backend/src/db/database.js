import path from "path";
import fs from "fs";
import { fileURLToPath } from "url";
import { DatabaseSync } from "node:sqlite";

/**
 * SQLite database (built-in node:sqlite, no native deps — requires Node >=22).
 *
 * Holds cached metadata, play history, and cache-file bookkeeping so repeat
 * plays/searches are instant and audio/artwork can be served from disk.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA_DIR = path.resolve(__dirname, "../../data");
const DB_PATH = path.join(DATA_DIR, "aura.db");

if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });

export const db = new DatabaseSync(DB_PATH);

// Pragmas for a responsive local DB.
db.exec("PRAGMA journal_mode = WAL;");
db.exec("PRAGMA foreign_keys = ON;");

/** Idempotent schema creation (acts as our migration). */
export function migrate() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS songs (
      id          TEXT PRIMARY KEY,
      saavn_id    TEXT,
      source      TEXT,
      title       TEXT NOT NULL,
      artist      TEXT,
      album       TEXT,
      album_id    TEXT,
      image       TEXT,
      duration_ms INTEGER DEFAULT 0,
      stream_url  TEXT,
      has_lyrics  INTEGER DEFAULT 0,
      created_at  INTEGER
    );

    CREATE TABLE IF NOT EXISTS artists (
      id     TEXT PRIMARY KEY,
      name   TEXT NOT NULL,
      image  TEXT,
      source TEXT
    );

    CREATE TABLE IF NOT EXISTS albums (
      id     TEXT PRIMARY KEY,
      title  TEXT NOT NULL,
      artist TEXT,
      image  TEXT,
      year   INTEGER,
      source TEXT
    );

    CREATE TABLE IF NOT EXISTS podcasts (
      id          TEXT PRIMARY KEY,
      title       TEXT NOT NULL,
      description TEXT,
      image       TEXT,
      publisher   TEXT,
      source      TEXT
    );

    CREATE TABLE IF NOT EXISTS episodes (
      id           TEXT PRIMARY KEY,
      podcast_id   TEXT,
      title        TEXT NOT NULL,
      description  TEXT,
      image        TEXT,
      duration_ms  INTEGER DEFAULT 0,
      stream_url   TEXT,
      published_at TEXT,
      FOREIGN KEY (podcast_id) REFERENCES podcasts(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS play_history (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      song_id    TEXT,
      title      TEXT,
      artist     TEXT,
      source     TEXT,
      latency_ms INTEGER,
      played_at  INTEGER
    );

    CREATE TABLE IF NOT EXISTS cache_entries (
      key         TEXT PRIMARY KEY,   -- normalized "artist|title" or entity id
      type        TEXT,               -- 'audio' | 'artwork'
      file_path   TEXT,
      url         TEXT,
      source      TEXT,
      size        INTEGER DEFAULT 0,
      created_at  INTEGER,
      accessed_at INTEGER
    );

    CREATE INDEX IF NOT EXISTS idx_cache_type ON cache_entries(type);
    CREATE INDEX IF NOT EXISTS idx_play_history_played ON play_history(played_at);
  `);
  console.log("[db] migrated");
}

// Run immediately so importers (e.g. cache.js) can prepare statements safely.
migrate();

export default db;
