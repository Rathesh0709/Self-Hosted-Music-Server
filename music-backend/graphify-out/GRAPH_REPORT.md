# Graph Report - music-backend  (2026-06-08)

## Corpus Check
- 44 files · ~25,583 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 327 nodes · 628 edges · 15 communities (13 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Community 0|Community 0]]
- [[_COMMUNITY_Community 1|Community 1]]
- [[_COMMUNITY_Community 2|Community 2]]
- [[_COMMUNITY_Community 3|Community 3]]
- [[_COMMUNITY_Community 4|Community 4]]
- [[_COMMUNITY_Community 5|Community 5]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Community 7|Community 7]]
- [[_COMMUNITY_Community 8|Community 8]]
- [[_COMMUNITY_Community 9|Community 9]]
- [[_COMMUNITY_Community 10|Community 10]]
- [[_COMMUNITY_Community 11|Community 11]]
- [[_COMMUNITY_Community 12|Community 12]]
- [[_COMMUNITY_Community 14|Community 14]]

## God Nodes (most connected - your core abstractions)
1. `call()` - 15 edges
2. `decodeEntities()` - 12 edges
3. `cacheFirst()` - 11 edges
4. `resolvePlayback()` - 11 edges
5. `mbGet()` - 10 edges
6. `imageOf()` - 9 edges
7. `registerUser()` - 7 edges
8. `dedupeById()` - 7 edges
9. `searchSongs()` - 7 edges
10. `mapChannel()` - 7 edges

## Surprising Connections (you probably didn't know these)
- `matchOne()` --calls--> `searchSongs()`  [EXTRACTED]
  src/services/playlistMatcher.js → src/services/jiosaavn.js
- `resolvePlayback()` --calls--> `searchSongs()`  [EXTRACTED]
  src/services/resolver.js → src/services/jiosaavn.js
- `resolvePlayback()` --calls--> `getSongById()`  [EXTRACTED]
  src/services/resolver.js → src/services/jiosaavn.js
- `resolvePlayback()` --calls--> `saveSong()`  [EXTRACTED]
  src/services/resolver.js → src/services/cache.js
- `unifiedSearch()` --calls--> `saveSong()`  [EXTRACTED]
  src/services/searchAggregator.js → src/services/cache.js

## Import Cycles
- None detected.

## Communities (15 total, 2 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.09
Nodes (42): englishSongsRouter, featuredPlaylistsRouter, hindiSongsRouter, homeRouter, newReleasesRouter, popularAlbumsRouter, recommendedRouter, searchTrendingRouter (+34 more)

### Community 1 - "Community 1"
Cohesion: 0.08
Nodes (34): router, router, ARTWORK_DIR, AUDIO_DIR, audioFilePath(), CACHE_ROOT, cacheAudioInBackground(), cacheKey() (+26 more)

### Community 2 - "Community 2"
Cohesion: 0.15
Nodes (28): router, artistsOf(), BASE_PARAMS, call(), decodeEntities(), DES_KEY, getAlbum(), getArtist() (+20 more)

### Community 3 - "Community 3"
Cohesion: 0.10
Nodes (23): router, router, bareMagnet(), magnetFor(), map, rememberMagnet(), extractInfoHash(), parseSize() (+15 more)

### Community 4 - "Community 4"
Cohesion: 0.11
Nodes (26): router, router, releaseGroupCover(), artistKey(), dedupeBy(), norm(), searchAlbums(), searchArtists() (+18 more)

### Community 5 - "Community 5"
Cohesion: 0.12
Nodes (20): DATA_DIR, db, DB_PATH, __dirname, lyricsCache, router, songMetaStmt, addHistory() (+12 more)

### Community 6 - "Community 6"
Cohesion: 0.08
Nodes (23): author, dependencies, axios, bcryptjs, cors, crypto-js, dotenv, express (+15 more)

### Community 7 - "Community 7"
Cohesion: 0.18
Nodes (19): podcastRouter, podcastsRouter, attr(), channelImage(), __dirname, first(), getPodcast(), getPodcasts() (+11 more)

### Community 8 - "Community 8"
Cohesion: 0.27
Nodes (14): router, DATA_DIR, __dirname, ensureStore(), httpError(), loginUser(), publicUser(), readUsers() (+6 more)

### Community 9 - "Community 9"
Cohesion: 0.23
Nodes (15): bestStreamUrl(), decryptDownloadUrls(), BASE_PARAMS, call(), decodeEntities(), getShow(), http, imageOf() (+7 more)

### Community 10 - "Community 10"
Cohesion: 0.25
Nodes (7): englishSongs, featuredPlaylists, hindiSongs, newReleases, popularAlbums, recommended, trendingArtists

### Community 14 - "Community 14"
Cohesion: 0.17
Nodes (16): router, cleanForQuery(), mapLimit(), matchOne(), matchTracks(), norm(), similarity(), extractPlaylistId() (+8 more)

## Knowledge Gaps
- **94 isolated node(s):** `popularAlbums`, `newReleases`, `trendingArtists`, `recommended`, `featuredPlaylists` (+89 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **What connects `popularAlbums`, `newReleases`, `trendingArtists` to the rest of the system?**
  _94 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.08880666049953746 - nodes in this community are weakly interconnected._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.07751937984496124 - nodes in this community are weakly interconnected._
- **Should `Community 3` be split into smaller, more focused modules?**
  _Cohesion score 0.1010752688172043 - nodes in this community are weakly interconnected._
- **Should `Community 4` be split into smaller, more focused modules?**
  _Cohesion score 0.11428571428571428 - nodes in this community are weakly interconnected._
- **Should `Community 5` be split into smaller, more focused modules?**
  _Cohesion score 0.11692307692307692 - nodes in this community are weakly interconnected._
- **Should `Community 6` be split into smaller, more focused modules?**
  _Cohesion score 0.08333333333333333 - nodes in this community are weakly interconnected._