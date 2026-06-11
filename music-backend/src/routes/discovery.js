import express from "express";

import {
  popularAlbums,
  newReleases,
  trendingArtists,
  recommendedTracks,
  hindiSongs,
  englishSongs,
  featuredPlaylists,
  trendingSearches,
} from "../services/discovery.js";

/**
 * Discovery feeds for the Home screen. Each route returns a bare array (the
 * frontend repositories call getList). Failures degrade to [] so a section
 * just stays empty instead of breaking the page.
 *
 * Exposes individual routers (mounted at distinct paths in server.js) plus a
 * combined /home aggregate.
 */

function arrayRoute(fn) {
  const r = express.Router();
  r.get("/", async (_req, res) => {
    try {
      res.json(await fn());
    } catch (err) {
      console.error("[discovery]", err.message);
      res.json([]);
    }
  });
  return r;
}

export const popularAlbumsRouter = arrayRoute(popularAlbums);
export const newReleasesRouter = arrayRoute(newReleases);
export const recommendedRouter = arrayRoute(recommendedTracks);
export const hindiSongsRouter = arrayRoute(hindiSongs);
export const englishSongsRouter = arrayRoute(englishSongs);

// /trending/artists  and  /search/trending
export const trendingRouter = express.Router();
trendingRouter.get("/artists", async (_req, res) => {
  try {
    res.json(await trendingArtists());
  } catch (err) {
    console.error("[trending/artists]", err.message);
    res.json([]);
  }
});

export const featuredPlaylistsRouter = express.Router();
featuredPlaylistsRouter.get("/featured", async (_req, res) => {
  try {
    res.json(await featuredPlaylists());
  } catch (err) {
    console.error("[playlists/featured]", err.message);
    res.json([]);
  }
});

export const searchTrendingRouter = express.Router();
searchTrendingRouter.get("/", (_req, res) => {
  res.json(trendingSearches());
});

export const homeRouter = express.Router();
homeRouter.get("/", async (_req, res) => {
  try {
    const [albums, releases, artists, recs, hindi, english, playlists] =
      await Promise.all([
        popularAlbums().catch(() => []),
        newReleases().catch(() => []),
        trendingArtists().catch(() => []),
        recommendedTracks().catch(() => []),
        hindiSongs().catch(() => []),
        englishSongs().catch(() => []),
        featuredPlaylists().catch(() => []),
      ]);
    res.json({
      popularAlbums: albums,
      newReleases: releases,
      trendingArtists: artists,
      recommended: recs,
      hindiSongs: hindi,
      englishSongs: english,
      featuredPlaylists: playlists,
    });
  } catch (err) {
    console.error("[home]", err.message);
    res.json({});
  }
});
