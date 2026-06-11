import { useState, useCallback, useRef, useEffect } from 'react';
import './index.css';
import { searchMusic, getArtistAlbums, getAlbumTracks, findTorrent, getStreamUrl } from './api';

// ====== Icons (inline SVG components) ======
const Icons = {
  Search: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
  ),
  Home: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg>
  ),
  Music: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg>
  ),
  Play: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><polygon points="5 3 19 12 5 21 5 3"/></svg>
  ),
  Pause: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><rect x="6" y="4" width="4" height="16"/><rect x="14" y="4" width="4" height="16"/></svg>
  ),
  SkipBack: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polygon points="19 20 9 12 19 4 19 20"/><line x1="5" y1="19" x2="5" y2="5"/></svg>
  ),
  SkipForward: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polygon points="5 4 15 12 5 20 5 4"/><line x1="19" y1="5" x2="19" y2="19"/></svg>
  ),
  Volume2: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>
  ),
  VolumeX: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>
  ),
  Disc: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="3"/></svg>
  ),
  User: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
  ),
  Loader: () => (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="animate-spin"><path d="M21 12a9 9 0 1 1-6.219-8.56"/></svg>
  ),
  Album: () => (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/></svg>
  ),
};

// ====== Utility ======
function formatTime(seconds) {
  if (!seconds || isNaN(seconds)) return '0:00';
  const mins = Math.floor(seconds / 60);
  const secs = Math.floor(seconds % 60);
  return `${mins}:${secs.toString().padStart(2, '0')}`;
}

function formatDuration(ms) {
  if (!ms) return '--:--';
  return formatTime(ms / 1000);
}

function getArtistName(track) {
  if (track['artist-credit'] && track['artist-credit'].length > 0) {
    return track['artist-credit'].map(ac => ac.name || ac.artist?.name).join(', ');
  }
  return 'Unknown Artist';
}

// ====== Sidebar ======
function Sidebar({ view, onViewChange }) {
  return (
    <aside className="sidebar">
      <div className="sidebar-logo">
        <div className="sidebar-logo-icon">🎵</div>
        <span className="sidebar-logo-text">SoundTorrent</span>
      </div>
      <nav className="sidebar-nav">
        <div className="sidebar-section-title">Menu</div>
        <button
          className={`sidebar-nav-item ${view === 'home' ? 'active' : ''}`}
          onClick={() => onViewChange('home')}
        >
          <Icons.Home /> Home
        </button>
        <button
          className={`sidebar-nav-item ${view === 'search' ? 'active' : ''}`}
          onClick={() => onViewChange('search')}
        >
          <Icons.Search /> Search
        </button>
        <div className="sidebar-section-title">Library</div>
        <button className="sidebar-nav-item" onClick={() => onViewChange('search')}>
          <Icons.Music /> Tracks
        </button>
        <button className="sidebar-nav-item" onClick={() => onViewChange('search')}>
          <Icons.Album /> Albums
        </button>
        <button className="sidebar-nav-item" onClick={() => onViewChange('search')}>
          <Icons.User /> Artists
        </button>
      </nav>
    </aside>
  );
}

// ====== Search Bar ======
function SearchBar({ onSearch }) {
  const [query, setQuery] = useState('');
  const timerRef = useRef(null);

  const handleChange = (e) => {
    const val = e.target.value;
    setQuery(val);
    clearTimeout(timerRef.current);
    if (val.trim().length >= 2) {
      timerRef.current = setTimeout(() => onSearch(val.trim()), 500);
    }
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (query.trim().length >= 2) {
      clearTimeout(timerRef.current);
      onSearch(query.trim());
    }
  };

  return (
    <form className="search-container" onSubmit={handleSubmit}>
      <input
        id="search-input"
        className="search-input"
        type="text"
        placeholder="Search for songs, artists, or albums..."
        value={query}
        onChange={handleChange}
        autoComplete="off"
      />
      <span className="search-icon"><Icons.Search /></span>
    </form>
  );
}

// ====== Artist Card ======
function ArtistCard({ artist, onClick }) {
  const initial = (artist.name || '?')[0].toUpperCase();
  return (
    <div className="card animate-fade-in-up" onClick={() => onClick(artist)}>
      <div className="card-image" style={{ background: `hsl(${(artist.name || '').length * 37 % 360}, 50%, 25%)` }}>
        <span style={{ fontSize: 36, opacity: 0.6 }}>{initial}</span>
      </div>
      <div className="card-title">{artist.name}</div>
      <div className="card-subtitle">
        {artist.type || 'Artist'}
        {artist.country ? ` · ${artist.country}` : ''}
      </div>
    </div>
  );
}

// ====== Album Card ======
function AlbumCard({ album, onClick }) {
  const title = album.title || 'Unknown Album';
  const artistName = album['artist-credit']?.[0]?.name || 'Unknown';
  const year = album['first-release-date']?.slice(0, 4) || '';

  return (
    <div className="card animate-fade-in-up" onClick={() => onClick(album)}>
      <div className="card-image" style={{ background: `hsl(${title.length * 53 % 360}, 40%, 22%)` }}>
        <Icons.Disc />
        <button className="card-play-btn" onClick={(e) => { e.stopPropagation(); onClick(album); }}>
          <Icons.Play />
        </button>
      </div>
      <div className="card-title">{title}</div>
      <div className="card-subtitle">{artistName}{year ? ` · ${year}` : ''}</div>
    </div>
  );
}

// ====== Track Item ======
function TrackItem({ track, index, isActive, isLoading, onClick }) {
  const name = track.title || track.recording?.title || 'Unknown';
  const artist = getArtistName(track.recording || track);
  const album = track.releases?.[0]?.title || '';
  const duration = track.length || track.recording?.length;

  return (
    <div
      className={`track-item ${isActive ? 'active' : ''}`}
      onClick={() => onClick(track)}
    >
      <div className="track-number">
        {isActive && !isLoading ? (
          <div className="equalizer">
            <div className="equalizer-bar" /><div className="equalizer-bar" />
            <div className="equalizer-bar" /><div className="equalizer-bar" />
          </div>
        ) : isLoading && isActive ? (
          <div className="loading-spinner" style={{ width: 18, height: 18, borderWidth: 2 }} />
        ) : (
          index + 1
        )}
      </div>
      <div className="track-info">
        <div className="track-name">{name}</div>
        <div className="track-artist-name">{artist}</div>
      </div>
      <div className="track-album-name">{album}</div>
      <div className="track-duration">{formatDuration(duration)}</div>
    </div>
  );
}

// ====== Album Detail View ======
function AlbumDetailView({ album, onPlayTrack, currentTrack, isLoadingTrack }) {
  const [tracks, setTracks] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    setError(null);
    getAlbumTracks(album.id)
      .then(data => {
        if (!cancelled) {
          setTracks(data.tracks || []);
          setLoading(false);
        }
      })
      .catch(err => {
        if (!cancelled) {
          setError(err.message);
          setLoading(false);
        }
      });
    return () => { cancelled = true; };
  }, [album.id]);

  const artistName = album['artist-credit']?.[0]?.name || 'Unknown Artist';

  return (
    <div className="animate-fade-in-up">
      <div style={{ display: 'flex', gap: 24, marginBottom: 32, alignItems: 'flex-end' }}>
        <div style={{
          width: 180, height: 180, borderRadius: 'var(--radius-lg)',
          background: `hsl(${(album.title || '').length * 53 % 360}, 40%, 22%)`,
          display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 60, flexShrink: 0,
          boxShadow: 'var(--shadow-lg)',
        }}>
          <Icons.Disc />
        </div>
        <div>
          <div style={{ fontSize: 12, fontWeight: 600, textTransform: 'uppercase', color: 'var(--text-tertiary)', letterSpacing: 1 }}>Album</div>
          <h1 style={{ fontSize: 36, fontWeight: 800, letterSpacing: -1, margin: '4px 0 8px' }}>{album.title}</h1>
          <div style={{ color: 'var(--text-secondary)', fontSize: 14 }}>
            {artistName}
            {album['first-release-date'] ? ` · ${album['first-release-date'].slice(0, 4)}` : ''}
          </div>
        </div>
      </div>

      {loading ? (
        <div className="loading-container">
          <div className="loading-spinner" />
          <div className="loading-text">Loading tracks...</div>
        </div>
      ) : error ? (
        <div className="empty-state">
          <div className="empty-state-title">Failed to load</div>
          <div className="empty-state-subtitle">{error}</div>
        </div>
      ) : (
        <div className="track-list">
          {tracks.map((t, i) => (
            <TrackItem
              key={t.id || i}
              track={t}
              index={i}
              isActive={currentTrack && (currentTrack.id === t.id || currentTrack.id === t.recording?.id)}
              isLoading={isLoadingTrack}
              onClick={() => {
                const rec = t.recording || t;
                onPlayTrack({
                  id: rec.id,
                  title: rec.title || t.title,
                  artist: artistName,
                  album: album.title,
                });
              }}
            />
          ))}
        </div>
      )}
    </div>
  );
}

// ====== Artist Detail View ======
function ArtistDetailView({ artist, onAlbumClick }) {
  const [albums, setAlbums] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    getArtistAlbums(artist.id)
      .then(data => {
        if (!cancelled) {
          setAlbums(data || []);
          setLoading(false);
        }
      })
      .catch(() => {
        if (!cancelled) {
          setAlbums([]);
          setLoading(false);
        }
      });
    return () => { cancelled = true; };
  }, [artist.id]);

  return (
    <div className="animate-fade-in-up">
      <div style={{ display: 'flex', gap: 24, marginBottom: 32, alignItems: 'flex-end' }}>
        <div style={{
          width: 180, height: 180, borderRadius: '50%',
          background: `hsl(${(artist.name || '').length * 37 % 360}, 50%, 25%)`,
          display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 60, flexShrink: 0,
          boxShadow: 'var(--shadow-lg)',
        }}>
          {(artist.name || '?')[0].toUpperCase()}
        </div>
        <div>
          <div style={{ fontSize: 12, fontWeight: 600, textTransform: 'uppercase', color: 'var(--text-tertiary)', letterSpacing: 1 }}>Artist</div>
          <h1 style={{ fontSize: 36, fontWeight: 800, letterSpacing: -1, margin: '4px 0 8px' }}>{artist.name}</h1>
          <div style={{ color: 'var(--text-secondary)', fontSize: 14 }}>
            {artist.type || 'Artist'}
            {artist.country ? ` · ${artist.country}` : ''}
            {artist['life-span']?.begin ? ` · Since ${artist['life-span'].begin.slice(0, 4)}` : ''}
          </div>
        </div>
      </div>

      <div className="section-header">
        <h2 className="section-title">Albums</h2>
        {albums && <span className="section-count">{albums.length} albums</span>}
      </div>

      {loading ? (
        <div className="loading-container">
          <div className="loading-spinner" />
          <div className="loading-text">Loading discography...</div>
        </div>
      ) : (
        <div className="cards-grid">
          {albums.map(a => (
            <AlbumCard key={a.id} album={a} onClick={onAlbumClick} />
          ))}
        </div>
      )}
    </div>
  );
}

// ====== Music Player ======
function MusicPlayer({ track, streamStatus }) {
  const audioRef = useRef(null);
  const progressRef = useRef(null);
  const [isPlaying, setIsPlaying] = useState(false);
  const [currentTime, setCurrentTime] = useState(0);
  const [duration, setDuration] = useState(0);
  const [volume, setVolume] = useState(0.8);
  const [isMuted, setIsMuted] = useState(false);

  useEffect(() => {
    if (track?.streamUrl && audioRef.current) {
      audioRef.current.src = track.streamUrl;
      audioRef.current.load();
      audioRef.current.play().then(() => setIsPlaying(true)).catch(() => {});
    }
  }, [track?.streamUrl]);

  useEffect(() => {
    if (audioRef.current) {
      audioRef.current.volume = isMuted ? 0 : volume;
    }
  }, [volume, isMuted]);

  const togglePlay = () => {
    if (!audioRef.current) return;
    if (isPlaying) {
      audioRef.current.pause();
      setIsPlaying(false);
    } else {
      audioRef.current.play().then(() => setIsPlaying(true)).catch(() => {});
    }
  };

  const handleTimeUpdate = () => {
    if (audioRef.current) {
      setCurrentTime(audioRef.current.currentTime);
    }
  };

  const handleLoadedMetadata = () => {
    if (audioRef.current) {
      setDuration(audioRef.current.duration);
    }
  };

  const handleProgressClick = (e) => {
    if (!progressRef.current || !audioRef.current || !duration) return;
    const rect = progressRef.current.getBoundingClientRect();
    const ratio = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
    audioRef.current.currentTime = ratio * duration;
  };

  const handleVolumeClick = (e) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const ratio = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
    setVolume(ratio);
    setIsMuted(false);
  };

  const progress = duration ? (currentTime / duration) * 100 : 0;

  if (!track) return null;

  return (
    <div className="player-bar animate-fade-in">
      <audio
        ref={audioRef}
        onTimeUpdate={handleTimeUpdate}
        onLoadedMetadata={handleLoadedMetadata}
        onEnded={() => setIsPlaying(false)}
        onPause={() => setIsPlaying(false)}
        onPlay={() => setIsPlaying(true)}
        preload="auto"
      />

      {/* Track Info */}
      <div className="player-track-info">
        <div className={`player-artwork ${isPlaying ? 'playing' : ''}`}>
          🎵
        </div>
        <div className="player-text">
          <div className="player-track-name">{track.title}</div>
          <div className="player-artist-label">
            {track.artist}
            {streamStatus === 'loading' && (
              <span className="status-badge loading" style={{ marginLeft: 8 }}>
                <div className="loading-spinner" style={{ width: 10, height: 10, borderWidth: 1.5 }} />
                Buffering
              </span>
            )}
            {streamStatus === 'streaming' && (
              <span className="status-badge streaming" style={{ marginLeft: 8 }}>● Live</span>
            )}
            {streamStatus === 'error' && (
              <span className="status-badge error" style={{ marginLeft: 8 }}>● Error</span>
            )}
          </div>
        </div>
      </div>

      {/* Controls */}
      <div className="player-controls">
        <div className="player-buttons">
          <button className="player-btn" title="Previous"><Icons.SkipBack /></button>
          <button className="player-btn player-btn-main" onClick={togglePlay} title={isPlaying ? 'Pause' : 'Play'}>
            {isPlaying ? <Icons.Pause /> : <Icons.Play />}
          </button>
          <button className="player-btn" title="Next"><Icons.SkipForward /></button>
        </div>
        <div className="player-progress-container">
          <span className="player-time">{formatTime(currentTime)}</span>
          <div className="player-progress-bar" ref={progressRef} onClick={handleProgressClick}>
            <div className="player-progress-fill" style={{ width: `${progress}%` }} />
          </div>
          <span className="player-time">{formatTime(duration)}</span>
        </div>
      </div>

      {/* Volume */}
      <div className="player-volume">
        <button className="player-btn" onClick={() => setIsMuted(!isMuted)}>
          {isMuted || volume === 0 ? <Icons.VolumeX /> : <Icons.Volume2 />}
        </button>
        <div className="volume-slider" onClick={handleVolumeClick}>
          <div className="volume-fill" style={{ width: `${(isMuted ? 0 : volume) * 100}%` }} />
        </div>
      </div>
    </div>
  );
}

// ====== Search Results View ======
function SearchResults({ results, onArtistClick, onAlbumClick, onTrackPlay, currentTrack, isLoadingTrack }) {
  const { artists = [], albums = [], tracks = [] } = results;

  return (
    <div>
      {artists.length > 0 && (
        <>
          <div className="section-header">
            <h2 className="section-title">Artists</h2>
            <span className="section-count">{artists.length}</span>
          </div>
          <div className="cards-grid">
            {artists.slice(0, 6).map(a => (
              <ArtistCard key={a.id} artist={a} onClick={onArtistClick} />
            ))}
          </div>
        </>
      )}

      {albums.length > 0 && (
        <>
          <div className="section-header">
            <h2 className="section-title">Albums</h2>
            <span className="section-count">{albums.length}</span>
          </div>
          <div className="cards-grid">
            {albums.slice(0, 6).map(a => (
              <AlbumCard key={a.id} album={a} onClick={onAlbumClick} />
            ))}
          </div>
        </>
      )}

      {tracks.length > 0 && (
        <>
          <div className="section-header">
            <h2 className="section-title">Tracks</h2>
            <span className="section-count">{tracks.length}</span>
          </div>
          <div className="track-list">
            {tracks.map((t, i) => (
              <TrackItem
                key={t.id || i}
                track={t}
                index={i}
                isActive={currentTrack && currentTrack.id === t.id}
                isLoading={isLoadingTrack}
                onClick={() => {
                  onTrackPlay({
                    id: t.id,
                    title: t.title,
                    artist: getArtistName(t),
                    album: t.releases?.[0]?.title || '',
                  });
                }}
              />
            ))}
          </div>
        </>
      )}
    </div>
  );
}

// ====== Home View ======
function HomeView({ onSearch }) {
  return (
    <div className="hero-section">
      <div className="empty-state-icon">🎧</div>
      <h1 className="hero-title">SoundTorrent</h1>
      <p className="hero-subtitle">
        Discover and stream music from the decentralized web. Search for your favorite artists,
        albums, and tracks — powered by torrents.
      </p>
      <SearchBar onSearch={onSearch} />
    </div>
  );
}

// ====== Main App ======
export default function App() {
  const [view, setView] = useState('home');           // 'home' | 'search' | 'artist' | 'album'
  const [searchResults, setSearchResults] = useState(null);
  const [searchLoading, setSearchLoading] = useState(false);
  const [searchError, setSearchError] = useState(null);
  const [selectedArtist, setSelectedArtist] = useState(null);
  const [selectedAlbum, setSelectedAlbum] = useState(null);

  // Player state
  const [currentTrack, setCurrentTrack] = useState(null);
  const [streamStatus, setStreamStatus] = useState(null); // null | 'loading' | 'streaming' | 'error'
  const [isLoadingTrack, setIsLoadingTrack] = useState(false);

  const handleSearch = useCallback(async (query) => {
    setView('search');
    setSearchLoading(true);
    setSearchError(null);
    setSelectedArtist(null);
    setSelectedAlbum(null);
    try {
      const data = await searchMusic(query);
      setSearchResults(data);
    } catch (err) {
      setSearchError(err.message);
    } finally {
      setSearchLoading(false);
    }
  }, []);

  const handleArtistClick = useCallback((artist) => {
    setSelectedArtist(artist);
    setSelectedAlbum(null);
    setView('artist');
  }, []);

  const handleAlbumClick = useCallback((album) => {
    setSelectedAlbum(album);
    setView('album');
  }, []);

  const handlePlayTrack = useCallback(async (trackInfo) => {
    // trackInfo: { id, title, artist, album }
    setIsLoadingTrack(true);
    setStreamStatus('loading');
    setCurrentTrack({ ...trackInfo, streamUrl: null });

    try {
      const { torrents } = await findTorrent(trackInfo.artist, trackInfo.title);
      if (!torrents || torrents.length === 0) {
        setStreamStatus('error');
        setIsLoadingTrack(false);
        return;
      }
      const best = torrents[0];
      const magnetLink = best.magnetLink || best.magnet || best.link;
      if (!magnetLink) {
        setStreamStatus('error');
        setIsLoadingTrack(false);
        return;
      }
      const streamUrl = getStreamUrl(magnetLink);
      setCurrentTrack(prev => ({ ...prev, streamUrl }));
      setStreamStatus('streaming');
    } catch (err) {
      console.error('Torrent search error:', err);
      setStreamStatus('error');
    } finally {
      setIsLoadingTrack(false);
    }
  }, []);

  const handleViewChange = useCallback((newView) => {
    if (newView === 'home') {
      setSelectedArtist(null);
      setSelectedAlbum(null);
    }
    setView(newView);
  }, []);

  const renderContent = () => {
    if (view === 'home') {
      return <HomeView onSearch={handleSearch} />;
    }

    if (view === 'artist' && selectedArtist) {
      return (
        <div className="main-body">
          <button
            className="sidebar-nav-item"
            style={{ marginBottom: 16, width: 'auto', display: 'inline-flex' }}
            onClick={() => { setSelectedArtist(null); setView('search'); }}
          >
            ← Back to results
          </button>
          <ArtistDetailView
            artist={selectedArtist}
            onAlbumClick={handleAlbumClick}
          />
        </div>
      );
    }

    if (view === 'album' && selectedAlbum) {
      return (
        <div className="main-body">
          <button
            className="sidebar-nav-item"
            style={{ marginBottom: 16, width: 'auto', display: 'inline-flex' }}
            onClick={() => {
              setSelectedAlbum(null);
              setView(selectedArtist ? 'artist' : 'search');
            }}
          >
            ← Back
          </button>
          <AlbumDetailView
            album={selectedAlbum}
            onPlayTrack={handlePlayTrack}
            currentTrack={currentTrack}
            isLoadingTrack={isLoadingTrack}
          />
        </div>
      );
    }

    // Search view
    return (
      <div>
        <div className="main-header">
          <SearchBar onSearch={handleSearch} />
        </div>
        <div className="main-body">
          {searchLoading ? (
            <div className="loading-container">
              <div className="loading-spinner" />
              <div className="loading-text">Searching the universe of music...</div>
            </div>
          ) : searchError ? (
            <div className="empty-state">
              <div className="empty-state-icon">⚠️</div>
              <div className="empty-state-title">Search failed</div>
              <div className="empty-state-subtitle">{searchError}</div>
            </div>
          ) : searchResults ? (
            <SearchResults
              results={searchResults}
              onArtistClick={handleArtistClick}
              onAlbumClick={handleAlbumClick}
              onTrackPlay={handlePlayTrack}
              currentTrack={currentTrack}
              isLoadingTrack={isLoadingTrack}
            />
          ) : (
            <div className="empty-state">
              <div className="empty-state-icon">🔍</div>
              <div className="empty-state-title">Find your sound</div>
              <div className="empty-state-subtitle">
                Search for artists, albums, or tracks above to get started
              </div>
            </div>
          )}
        </div>
      </div>
    );
  };

  return (
    <div className="app-layout">
      <Sidebar view={view} onViewChange={handleViewChange} />
      <main className="main-content">
        <div className="main-scroll">
          {renderContent()}
        </div>
      </main>
      <MusicPlayer track={currentTrack} streamStatus={streamStatus} />
    </div>
  );
}
