import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';

import '../../core/constants/app_constants.dart';
import '../../models/track.dart';
import '../../services/api/api_endpoints.dart';
import '../../services/api/wake_service.dart';
import '../../services/storage/hive_service.dart';

/// Background-capable audio handler backed by just_audio.
///
/// Bridges [AudioService] (notification / lock-screen / background) with a
/// [ConcatenatingAudioSource] queue, exposing playback state to the app.
class AuraAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  AuraAudioHandler() {
    _init();
  }

  final AudioPlayer _player = AudioPlayer();
  ConcatenatingAudioSource _playlist = ConcatenatingAudioSource(children: []);
  final List<Track> _tracks = [];

  /// Emits a user-facing message when a track fails to play.
  final PublishSubject<String> lastError = PublishSubject<String>();

  AudioPlayer get player => _player;
  List<Track> get tracks => List.unmodifiable(_tracks);

  Future<void> _init() async {
    // Forward playback events to the state stream. Handle source errors (e.g. a
    // 404 when no torrent is found) by resetting to idle so the UI doesn't hang
    // on a spinner; the error is also exposed via [lastError].
    _player.playbackEventStream.map(_transformEvent).listen(
      playbackState.add,
      onError: (Object e, StackTrace _) {
        _handlePlaybackError(e);
      },
    );

    _player.durationStream.listen((d) {
      final idx = _player.currentIndex;
      if (idx != null && idx < queue.value.length && d != null) {
        final updated = queue.value[idx].copyWith(duration: d);
        final newQueue = [...queue.value]..[idx] = updated;
        queue.add(newQueue);
        mediaItem.add(updated);
      }
    });

    _player.currentIndexStream.listen((index) {
      if (index != null && index < queue.value.length) {
        mediaItem.add(queue.value[index]);
      }
    });

    // Persist listen progress (per-track resume + last-session) a few times a
    // minute while playing, so quitting mid-track resumes where you left off.
    _player.positionStream
        .throttleTime(const Duration(seconds: 5))
        .listen((pos) {
      if (_player.playing) _persistProgress(pos);
    });

    try {
      await _player.setAudioSource(_playlist);
    } catch (_) {/* empty queue at startup */}
  }

  /// Saves the current track's position and the whole session so the next
  /// launch (and a later replay of the same track) resumes from this point.
  void _persistProgress(Duration pos) {
    final idx = _player.currentIndex;
    if (idx == null || idx < 0 || idx >= _tracks.length) return;
    final track = _tracks[idx];
    final total = _player.duration ?? track.duration;
    HiveService.instance.savePlaybackPosition(track.id, pos, total);
    HiveService.instance.saveLastSession({
      'index': idx,
      'positionMs': pos.inMilliseconds,
      'tracks': _tracks.map((t) => t.toJson()).toList(),
    });
  }

  // ---------------------------------------------------------------------------
  // Source resolution
  // ---------------------------------------------------------------------------
  Uri _resolveUri(Track track) {
    // 1. Local downloaded file (offline playback).
    final download = HiveService.instance.getDownload(track.id);
    if (download != null &&
        download.isComplete &&
        File(download.filePath).existsSync()) {
      return Uri.file(download.filePath);
    }
    // 2. Explicit stream url.
    if (track.streamUrl != null && track.streamUrl!.isNotEmpty) {
      return Uri.parse(track.streamUrl!);
    }
    // 3. Torrent stream endpoint (explicit infoHash from torrent search).
    if (track.infoHash != null && track.fileIdx != null) {
      return Uri.parse(
          ApiEndpoints.streamUrl(track.infoHash!, track.fileIdx!));
    }
    // 4. Metadata-only track (e.g. a MusicBrainz search result with no source):
    //    let the backend resolve a torrent and redirect to /stream. Send artist
    //    and title separately so the backend can try progressively simpler
    //    searches (the artist credit can be a long comma-joined list).
    final firstArtist = track.artistName.split(',').first.trim();
    final params = {
      'artist': firstArtist,
      'title': track.title,
    };
    final query = Uri(queryParameters: params).query;
    return Uri.parse('${AppConstants.baseUrl}/play?$query');
  }

  MediaItem _toMediaItem(Track t) => MediaItem(
        id: t.id,
        title: t.title,
        artist: t.artistName,
        album: t.albumName,
        duration: t.duration == Duration.zero ? null : t.duration,
        artUri: t.artwork.isNotEmpty ? Uri.tryParse(t.artwork) : null,
        extras: t.toJson(),
      );

  AudioSource _toSource(Track t) =>
      AudioSource.uri(_resolveUri(t), tag: _toMediaItem(t));

  // ---------------------------------------------------------------------------
  // Public playback API
  // ---------------------------------------------------------------------------

  /// Replace the queue with [newTracks] and start playing at [startIndex].
  Future<void> setQueue(List<Track> newTracks, {int startIndex = 0}) async {
    if (newTracks.isEmpty) return;
    final start = startIndex.clamp(0, newTracks.length - 1);
    _tracks
      ..clear()
      ..addAll(newTracks);
    queue.add(newTracks.map(_toMediaItem).toList());
    // Build a fresh source and load it atomically with the start index — far
    // more reliable than mutating the live source then seeking, which could
    // race the platform and leave playback stuck on the first item.
    _playlist = ConcatenatingAudioSource(
      children: newTracks.map(_toSource).toList(),
    );
    final resume = HiveService.instance.playbackPosition(newTracks[start].id);
    await _player.setAudioSource(
      _playlist,
      initialIndex: start,
      initialPosition: resume,
    );
    play();
  }

  Future<void> playTrack(Track track) => setQueue([track]);

  /// Restores the last session's queue without auto-playing — used on app
  /// launch so the user sees and can resume what they were last listening to.
  Future<void> restoreSession() async {
    if (_tracks.isNotEmpty) return; // already have an active queue
    final session = HiveService.instance.lastSession;
    if (session == null) return;
    final rawTracks = (session['tracks'] as List?) ?? const [];
    final tracks = rawTracks
        .whereType<Map>()
        .map((m) => Track.fromJson(m.cast<String, dynamic>()))
        .toList();
    if (tracks.isEmpty) return;
    final idx = (session['index'] as int? ?? 0).clamp(0, tracks.length - 1);
    final resume =
        Duration(milliseconds: session['positionMs'] as int? ?? 0);
    _tracks
      ..clear()
      ..addAll(tracks);
    queue.add(tracks.map(_toMediaItem).toList());
    mediaItem.add(queue.value[idx]);
    _playlist =
        ConcatenatingAudioSource(children: tracks.map(_toSource).toList());
    try {
      await _player.setAudioSource(
        _playlist,
        initialIndex: idx,
        initialPosition: resume,
      );
    } catch (_) {/* sources may be unreachable until wake; queue still shows */}
  }

  /// Handles a playback source error. If the failing track streams from our
  /// backend and the server is asleep, wake it and resume from the same spot;
  /// otherwise surface the error to the UI.
  Future<void> _handlePlaybackError(Object e) async {
    final idx = _player.currentIndex ?? 0;
    final track = (idx >= 0 && idx < _tracks.length)
        ? _tracks[idx]
        : (_tracks.isNotEmpty ? _tracks.first : null);

    if (track != null) {
      final url = _resolveUri(track).toString();
      if (await WakeService.instance.wakeIfBackend(url)) {
        try {
          _playlist = ConcatenatingAudioSource(
            children: _tracks.map(_toSource).toList(),
          );
          await _player.setAudioSource(_playlist, initialIndex: idx);
          play();
          return; // recovered
        } catch (_) {/* fall through to error */}
      }
    }

    lastError.add(e is PlayerException
        ? 'No playable source for this track.'
        : 'Playback error.');
    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.idle,
      playing: false,
    ));
  }

  @override
  Future<void> addQueueItem(MediaItem mediaItem) async {
    final track = Track.fromJson(mediaItem.extras!.cast<String, dynamic>());
    _tracks.add(track);
    queue.add([...queue.value, mediaItem]);
    await _playlist.add(_toSource(track));
  }

  Future<void> addTrackToQueue(Track track) =>
      addQueueItem(_toMediaItem(track));

  @override
  Future<void> removeQueueItemAt(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    _tracks.removeAt(index);
    final q = [...queue.value]..removeAt(index);
    queue.add(q);
    await _playlist.removeAt(index);
  }

  /// Reorder the queue (drag-to-reorder in the queue sheet).
  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _tracks.length) return;
    if (newIndex < 0 || newIndex >= _tracks.length) return;
    if (oldIndex == newIndex) return;
    final track = _tracks.removeAt(oldIndex);
    _tracks.insert(newIndex, track);
    final q = [...queue.value];
    final item = q.removeAt(oldIndex);
    q.insert(newIndex, item);
    queue.add(q);
    await _playlist.move(oldIndex, newIndex);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    await _player.seek(Duration.zero, index: index);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode == AudioServiceShuffleMode.all;
    await _player.setShuffleModeEnabled(enabled);
    if (enabled) await _player.shuffle();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await _player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group =>
        LoopMode.all,
      AudioServiceRepeatMode.none => LoopMode.off,
    });
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
    );
  }

  Future<void> dispose() => _player.dispose();
}
