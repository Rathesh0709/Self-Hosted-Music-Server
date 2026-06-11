import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../models/track.dart';
import '../services/audio/audio_player_handler.dart';
import 'core_providers.dart';
import 'recommendation_provider.dart';

/// Combined position/duration/buffered snapshot for the seek bar.
class PositionData {
  const PositionData(this.position, this.buffered, this.duration);
  final Duration position;
  final Duration buffered;
  final Duration duration;
  static const zero =
      PositionData(Duration.zero, Duration.zero, Duration.zero);
}

class PlayerUiState {
  const PlayerUiState({
    this.current,
    this.isPlaying = false,
    this.processing = AudioProcessingState.idle,
    this.shuffle = false,
    this.repeat = AudioServiceRepeatMode.none,
    this.queue = const [],
    this.queueIndex = 0,
    this.speed = 1.0,
    this.context = '',
  });

  final Track? current;
  final bool isPlaying;
  final AudioProcessingState processing;
  final bool shuffle;
  final AudioServiceRepeatMode repeat;
  final List<Track> queue;
  final int queueIndex;
  final double speed;

  /// Where playback was started from ("Search", an album/playlist title, etc.) —
  /// shown as the "PLAYING FROM" label.
  final String context;

  bool get hasTrack => current != null;
  bool get isBuffering =>
      processing == AudioProcessingState.loading ||
      processing == AudioProcessingState.buffering;

  PlayerUiState copyWith({
    Track? current,
    bool? isPlaying,
    AudioProcessingState? processing,
    bool? shuffle,
    AudioServiceRepeatMode? repeat,
    List<Track>? queue,
    int? queueIndex,
    double? speed,
    String? context,
  }) =>
      PlayerUiState(
        current: current ?? this.current,
        isPlaying: isPlaying ?? this.isPlaying,
        processing: processing ?? this.processing,
        shuffle: shuffle ?? this.shuffle,
        repeat: repeat ?? this.repeat,
        queue: queue ?? this.queue,
        queueIndex: queueIndex ?? this.queueIndex,
        speed: speed ?? this.speed,
        context: context ?? this.context,
      );
}

final playerProvider =
    StateNotifierProvider<PlayerController, PlayerUiState>((ref) {
  return PlayerController(ref.watch(audioHandlerProvider), ref);
});

/// Emits user-facing playback error messages (e.g. no source found).
final playerErrorProvider = StreamProvider<String>(
    (ref) => ref.watch(playerProvider.notifier).errors);

class PlayerController extends StateNotifier<PlayerUiState> {
  PlayerController(this._handler, this._ref) : super(const PlayerUiState()) {
    _listen();
  }

  final AuraAudioHandler _handler;
  final Ref _ref;
  bool _extendingRadio = false;

  /// User-facing playback error messages (e.g. no source found).
  Stream<String> get errors => _handler.lastError.stream;

  void _listen() {
    _handler.playbackState.listen((s) {
      state = state.copyWith(
        isPlaying: s.playing,
        processing: s.processingState,
        speed: s.speed,
        queueIndex: s.queueIndex ?? state.queueIndex,
      );
      // Autoplay radio: when the queue finishes, append related songs so
      // playback continues (Spotify-style) instead of stopping on the last track.
      if (s.processingState == AudioProcessingState.completed) {
        _extendWithRadio();
      }
    });

    _handler.mediaItem.listen((item) {
      if (item?.extras != null) {
        final track = Track.fromJson(item!.extras!.cast<String, dynamic>());
        state = state.copyWith(current: track);
        // Records locally + syncs to the account (universal recently played).
        _ref.read(recentlyPlayedProvider.notifier).record(track);
      }
    });

    _handler.queue.listen((q) {
      state = state.copyWith(
        queue: q
            .where((m) => m.extras != null)
            .map((m) => Track.fromJson(m.extras!.cast<String, dynamic>()))
            .toList(),
      );
    });
  }

  /// Fetches related songs for the current track and appends them, then resumes
  /// playback — making "next" always work even for a single-song play.
  Future<void> _extendWithRadio() async {
    if (_extendingRadio) return;
    if (state.repeat != AudioServiceRepeatMode.none) return; // repeat handles it
    final seed = state.current;
    if (seed == null) return;
    _extendingRadio = true;
    try {
      final related = await _ref.read(searchRepositoryProvider).relatedTracks(seed);
      final fresh = related
          .where((t) => t.id != seed.id && (t.streamUrl?.isNotEmpty ?? false))
          .take(10)
          .toList();
      if (fresh.isEmpty) return;
      final startAt = _handler.tracks.length;
      for (final t in fresh) {
        await _handler.addTrackToQueue(t);
      }
      await _handler.skipToQueueItem(startAt);
      await _handler.play();
    } catch (_) {
      /* radio is best-effort */
    } finally {
      _extendingRadio = false;
    }
  }

  // --- Transport ----------------------------------------------------------
  Future<void> playTracks(
    List<Track> tracks, {
    int startIndex = 0,
    String context = '',
  }) {
    state = state.copyWith(context: context);
    return _handler.setQueue(tracks, startIndex: startIndex);
  }

  Future<void> playTrack(Track track, {String context = ''}) {
    state = state.copyWith(context: context);
    return _handler.playTrack(track);
  }

  /// Plays [track] immediately, then fills the queue with other songs by the
  /// same artist (used when playing from search results, instead of queueing
  /// the unrelated other results).
  Future<void> playFromSearch(Track track) async {
    state = state.copyWith(context: 'Search results');
    await _handler.playTrack(track);
    try {
      final more = await _ref.read(searchRepositoryProvider).artistTracks(track);
      for (final t in more.take(20)) {
        await _handler.addTrackToQueue(t);
      }
    } catch (_) {
      /* best-effort; the seed is already playing */
    }
  }

  Future<void> togglePlay() =>
      state.isPlaying ? _handler.pause() : _handler.play();

  Future<void> next() => _handler.skipToNext();
  Future<void> previous() => _handler.skipToPrevious();
  Future<void> seek(Duration position) => _handler.seek(position);

  /// Seeks relative to the current position (e.g. -10s / +10s), clamped to the
  /// track bounds.
  Future<void> seekBy(Duration delta) {
    final player = _handler.player;
    final target = player.position + delta;
    final duration = player.duration ?? Duration.zero;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (duration > Duration.zero && target > duration ? duration : target);
    return _handler.seek(clamped);
  }
  Future<void> skipTo(int index) => _handler.skipToQueueItem(index);
  Future<void> addToQueue(Track track) => _handler.addTrackToQueue(track);
  Future<void> removeFromQueue(int index) => _handler.removeQueueItemAt(index);
  Future<void> reorderQueue(int oldIndex, int newIndex) =>
      _handler.moveQueueItem(oldIndex, newIndex);

  Future<void> toggleShuffle() async {
    final next = !state.shuffle;
    state = state.copyWith(shuffle: next);
    await _handler.setShuffleMode(
        next ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none);
  }

  Future<void> cycleRepeat() async {
    final next = switch (state.repeat) {
      AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
      AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
      _ => AudioServiceRepeatMode.none,
    };
    state = state.copyWith(repeat: next);
    await _handler.setRepeatMode(next);
  }

  Future<void> setSpeed(double speed) async {
    state = state.copyWith(speed: speed);
    await _handler.setSpeed(speed);
  }
}

/// High-frequency position stream kept separate so only the seek bar rebuilds.
///
/// Uses just_audio's throttled [createPositionStream] (~4 updates/sec) instead
/// of the raw per-frame [positionStream] — far fewer rebuilds, which noticeably
/// cuts CPU/GPU wakeups (battery + heat) while a track plays.
final positionProvider = StreamProvider.autoDispose<PositionData>((ref) {
  final player = ref.watch(audioHandlerProvider).player;
  final positions = player.createPositionStream(
    minPeriod: const Duration(milliseconds: 250),
    maxPeriod: const Duration(milliseconds: 500),
  );
  return Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
    positions,
    player.bufferedPositionStream,
    player.durationStream,
    (pos, buf, dur) => PositionData(pos, buf, dur ?? Duration.zero),
  );
});
