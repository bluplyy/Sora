import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/song_model.dart';
import '../data/repositories/audio_query_repository.dart';
import 'audio_settings_notifier.dart';
import 'sora_audio_handler.dart';

class AudioPlayerState {
  final List<SoraSong> queue;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final bool isShuffle;
  final LoopMode loopMode;

  const AudioPlayerState({
    this.queue = const [],
    this.currentIndex = -1,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isShuffle = false,
    this.loopMode = LoopMode.off,
  });

  SoraSong? get currentSong =>
      (currentIndex >= 0 && currentIndex < queue.length)
          ? queue[currentIndex]
          : null;

  List<SoraSong> get upNext =>
      (currentIndex >= 0 && currentIndex + 1 < queue.length)
          ? queue.sublist(currentIndex + 1)
          : const [];

  AudioPlayerState copyWith({
    List<SoraSong>? queue,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    bool? isShuffle,
    LoopMode? loopMode,
  }) {
    return AudioPlayerState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffle: isShuffle ?? this.isShuffle,
      loopMode: loopMode ?? this.loopMode,
    );
  }
}

class AudioPlayerNotifier extends StateNotifier<AudioPlayerState> {
  final SoraAudioHandler? _handler;
  late final AudioQueryRepository? _repo;
  late final Ref? _ref;

  late AudioPlayer _activePlayer;
  late AudioPlayer _standbyPlayer;
  Timer? _crossfadeTimer;
  bool _isCrossfading = false;
  bool _hasGaplessPlaylist = false;

  final List<StreamSubscription<dynamic>> _subs = [];

  AudioPlayerNotifier({
    SoraAudioHandler? handler,
    AudioQueryRepository? repo,
    Ref? ref,
  })  : _handler = handler,
        super(const AudioPlayerState()) {
    _repo = repo;
    _ref = ref;
    _activePlayer = handler?.activePlayer ?? AudioPlayer();
    _standbyPlayer = AudioPlayer();
    if (handler != null) {
      handler.onNextRequested = next;
      handler.onPreviousRequested = previous;
      handler.onTogglePlayPauseRequested = togglePlayPause;
      handler.onSeekRequested = seek;
    }
    _attachPlayerListeners(_activePlayer);
  }

  AudioSettingsState get _settings =>
      _ref?.read(audioSettingsProvider) ?? const AudioSettingsState();

  void _attachPlayerListeners(AudioPlayer player) {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();

    _subs.add(
      player.playerStateStream.listen((playerState) {
        if (!mounted) return;
        state = state.copyWith(isPlaying: playerState.playing);
        _handler?.broadcastState(
          playing: playerState.playing,
          processingState: playerState.processingState,
          position: player.position,
          bufferedPosition: player.bufferedPosition,
          speed: player.speed,
        );

        if (playerState.processingState == ProcessingState.completed &&
            !_isCrossfading) {
          if (state.loopMode == LoopMode.one) {
            player.seek(Duration.zero);
            player.play();
          } else {
            next();
          }
        }
      }),
    );

    _subs.add(
      player.positionStream.listen((pos) {
        if (!mounted) return;
        state = state.copyWith(position: pos);
        _checkCrossfadeTrigger(pos, player.duration);
      }),
    );

    _subs.add(
      player.durationStream.listen((dur) {
        if (!mounted) return;
        if (dur != null) {
          state = state.copyWith(duration: dur);
        }
      }),
    );

    // Sync currentIndex automatically when gapless playlist advances naturally
    _subs.add(
      player.currentIndexStream.listen((idx) {
        if (!mounted || idx == null) return;
        if (_settings.gaplessPlayback &&
            !_settings.crossfadeEnabled &&
            idx >= 0 &&
            idx < state.queue.length &&
            idx != state.currentIndex) {
          state = state.copyWith(currentIndex: idx);
          _syncMetadata(state.queue[idx]);
        }
      }),
    );
  }

  AudioSource? _sourceForSong(SoraSong song) {
    if (!kIsWeb && song.data != null && song.data!.isNotEmpty) {
      return AudioSource.file(song.data!);
    }
    if (song.uri != null && song.uri!.isNotEmpty) {
      return AudioSource.uri(Uri.parse(song.uri!));
    }
    return null;
  }

  Future<void> setQueueAndPlay(List<SoraSong> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;
    _cancelCrossfade();
    final safeIdx = initialIndex.clamp(0, songs.length - 1);
    state = state.copyWith(queue: List<SoraSong>.from(songs), currentIndex: safeIdx);

    if (_settings.gaplessPlayback && !_settings.crossfadeEnabled) {
      final sources = <AudioSource>[];
      for (final s in songs) {
        final src = _sourceForSong(s);
        if (src != null) sources.add(src);
      }
      if (sources.length == songs.length && sources.isNotEmpty) {
        try {
          await _activePlayer.setVolume(1.0);
          await _activePlayer.setAudioSources(sources, initialIndex: safeIdx);
          _hasGaplessPlaylist = true;
          await _syncMetadata(songs[safeIdx]);
          await _activePlayer.play();
          return;
        } catch (e) {
          _hasGaplessPlaylist = false;
          debugPrint('Gapless setAudioSources fallback: $e');
        }
      }
    }

    _hasGaplessPlaylist = false;
    await playSong(songs[safeIdx]);
  }

  Future<void> playAtQueueIndex(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    _cancelCrossfade();
    final song = state.queue[index];
    state = state.copyWith(currentIndex: index, position: Duration.zero);

    if (_hasGaplessPlaylist &&
        _settings.gaplessPlayback &&
        !_settings.crossfadeEnabled) {
      try {
        await _activePlayer.setVolume(1.0);
        await _activePlayer.seek(Duration.zero, index: index);
        await _syncMetadata(song);
        await _activePlayer.play();
        return;
      } catch (e) {
        debugPrint('Gapless seek fallback: $e');
      }
    }

    _hasGaplessPlaylist = false;
    try {
      await _activePlayer.setVolume(1.0);
      if (!kIsWeb && song.data != null && song.data!.isNotEmpty) {
        await _activePlayer.setFilePath(song.data!);
      } else if (song.uri != null && song.uri!.isNotEmpty) {
        await _activePlayer.setUrl(song.uri!);
      } else {
        return;
      }
      await _syncMetadata(song);
      await _activePlayer.play();
    } catch (e) {
      debugPrint('Playback error: $e');
    }
  }

  Future<void> playSong(SoraSong song) async {
    _cancelCrossfade();
    final idx = state.queue.indexWhere((s) => s.id == song.id);
    if (idx != -1) {
      await playAtQueueIndex(idx);
      return;
    }

    _hasGaplessPlaylist = false;
    state = state.copyWith(queue: [song, ...state.queue], currentIndex: 0);

    try {
      await _activePlayer.setVolume(1.0);
      if (!kIsWeb && song.data != null && song.data!.isNotEmpty) {
        await _activePlayer.setFilePath(song.data!);
      } else if (song.uri != null && song.uri!.isNotEmpty) {
        await _activePlayer.setUrl(song.uri!);
      } else {
        return;
      }

      await _syncMetadata(song);
      await _activePlayer.play();
    } catch (e) {
      debugPrint('Playback error: $e');
    }
  }

  Future<void> _syncMetadata(SoraSong song) async {
    if (_handler == null) return;
    Uint8List? art = song.artworkBytes;
    if (art == null && _repo != null && song.id > 0) {
      art = await _repo.getArtwork(song.id);
    }
    await _handler.updateNowPlayingMetadata(song, artworkBytes: art);
  }

  void _checkCrossfadeTrigger(Duration position, Duration? totalDuration) {
    final settings = _settings;
    if (!settings.crossfadeEnabled || settings.crossfadeSeconds <= 0) return;
    if (_isCrossfading || !state.isPlaying || totalDuration == null) return;
    if (totalDuration.inSeconds <= settings.crossfadeSeconds + 1) return;

    final nextIdx = _computeNextIndex();
    if (nextIdx == null) return;

    final remaining = totalDuration - position;
    if (remaining.inMilliseconds > 0 &&
        remaining.inMilliseconds <= settings.crossfadeSeconds * 1000) {
      _startCrossfadeTo(nextIdx, settings.crossfadeSeconds);
    }
  }

  Future<void> _startCrossfadeTo(int nextIdx, int durationSec) async {
    if (_isCrossfading) return;
    _isCrossfading = true;

    final outgoing = _activePlayer;
    final incoming = _standbyPlayer;
    final nextSong = state.queue[nextIdx];

    try {
      await incoming.setVolume(0.0);
      if (!kIsWeb && nextSong.data != null && nextSong.data!.isNotEmpty) {
        await incoming.setFilePath(nextSong.data!);
      } else if (nextSong.uri != null && nextSong.uri!.isNotEmpty) {
        await incoming.setUrl(nextSong.uri!);
      } else {
        _isCrossfading = false;
        return;
      }

      await incoming.play();

      // Swap active player immediately for UI & controls
      _hasGaplessPlaylist = false;
      _activePlayer = incoming;
      _standbyPlayer = outgoing;
      _handler?.bindPlayer(_activePlayer);
      _attachPlayerListeners(_activePlayer);
      state = state.copyWith(currentIndex: nextIdx, position: Duration.zero);
      await _syncMetadata(nextSong);

      const stepMs = 50;
      final totalSteps = (durationSec * 1000 / stepMs).round().clamp(1, 300);
      int step = 0;

      _crossfadeTimer?.cancel();
      _crossfadeTimer = Timer.periodic(const Duration(milliseconds: stepMs), (timer) async {
        step++;
        final t = (step / totalSteps).clamp(0.0, 1.0);
        try {
          await incoming.setVolume(t);
          await outgoing.setVolume(1.0 - t);
        } catch (_) {}

        if (step >= totalSteps) {
          timer.cancel();
          _isCrossfading = false;
          try {
            await outgoing.stop();
            await outgoing.setVolume(1.0);
          } catch (_) {}
        }
      });
    } catch (e) {
      debugPrint('Crossfade error: $e');
      _isCrossfading = false;
    }
  }

  void _cancelCrossfade() {
    _crossfadeTimer?.cancel();
    _crossfadeTimer = null;
    if (_isCrossfading) {
      _isCrossfading = false;
      _standbyPlayer.stop();
      _standbyPlayer.setVolume(1.0);
      _activePlayer.setVolume(1.0);
    }
  }

  int? _computeNextIndex() {
    if (state.queue.isEmpty) return null;
    if (state.loopMode == LoopMode.one) return state.currentIndex;
    if (state.isShuffle && state.queue.length > 1) {
      var nextIndex = (state.currentIndex + 1 + DateTime.now().millisecond) %
          state.queue.length;
      if (nextIndex == state.currentIndex) {
        nextIndex = (state.currentIndex + 1) % state.queue.length;
      }
      return nextIndex;
    }
    final nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.queue.length) {
      return state.loopMode == LoopMode.all ? 0 : null;
    }
    return nextIndex;
  }

  Future<void> togglePlayPause() async {
    if (state.currentSong == null) {
      if (state.queue.isNotEmpty) {
        await playSong(state.queue.first);
      }
      return;
    }
    if (state.isPlaying) {
      await _activePlayer.pause();
    } else {
      await _activePlayer.play();
    }
  }

  Future<void> seek(Duration position) async {
    await _activePlayer.seek(position);
  }

  Future<void> next() async {
    if (state.queue.isEmpty) return;
    if (state.loopMode == LoopMode.one && state.currentSong != null) {
      await _activePlayer.seek(Duration.zero);
      await _activePlayer.play();
      return;
    }
    final nextIndex = _computeNextIndex();
    if (nextIndex == null) {
      await _activePlayer.pause();
      await _activePlayer.seek(Duration.zero);
      return;
    }
    await playAtQueueIndex(nextIndex);
  }

  Future<void> previous() async {
    if (state.queue.isEmpty) return;
    if (state.position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    int prevIndex = state.currentIndex - 1;
    if (prevIndex < 0) {
      prevIndex = state.queue.length - 1;
    }
    await playAtQueueIndex(prevIndex);
  }

  Future<void> playNextInQueue(SoraSong song) async {
    final updated = List<SoraSong>.from(state.queue);
    if (updated.isEmpty || state.currentIndex < 0) {
      await setQueueAndPlay([song]);
      return;
    }
    final insertPos = (state.currentIndex + 1).clamp(0, updated.length);
    updated.insert(insertPos, song);
    state = state.copyWith(queue: updated);
    if (_hasGaplessPlaylist) {
      final src = _sourceForSong(song);
      if (src != null) {
        try {
          await _activePlayer.insertAudioSource(insertPos, src);
        } catch (_) {}
      }
    }
  }

  Future<void> addToQueue(SoraSong song) async {
    final updated = List<SoraSong>.from(state.queue)..add(song);
    if (state.currentIndex < 0) {
      await setQueueAndPlay(updated);
    } else {
      state = state.copyWith(queue: updated);
      if (_hasGaplessPlaylist) {
        final src = _sourceForSong(song);
        if (src != null) {
          try {
            await _activePlayer.addAudioSource(src);
          } catch (_) {}
        }
      }
    }
  }

  Future<void> reorderUpNext(int oldUpNextIndex, int newUpNextIndex) async {
    if (state.currentIndex < 0) return;
    final offset = state.currentIndex + 1;
    final upNextCount = state.queue.length - offset;
    if (upNextCount <= 1) return;
    final clampedOld = oldUpNextIndex.clamp(0, upNextCount - 1);
    final clampedNew = newUpNextIndex.clamp(0, upNextCount - 1);
    if (clampedOld == clampedNew) return;

    final updated = List<SoraSong>.from(state.queue);
    final fromQueueIndex = offset + clampedOld;
    final toQueueIndex = offset + clampedNew;
    final item = updated.removeAt(fromQueueIndex);
    updated.insert(toQueueIndex, item);
    state = state.copyWith(queue: updated);
    if (_hasGaplessPlaylist) {
      try {
        await _activePlayer.moveAudioSource(fromQueueIndex, toQueueIndex);
      } catch (_) {}
    }
  }

  Future<void> clearUpNext() async {
    if (state.currentIndex < 0 || state.currentIndex >= state.queue.length) return;
    final start = state.currentIndex + 1;
    final end = state.queue.length;
    state = state.copyWith(
      queue: state.queue.sublist(0, start),
    );
    if (_hasGaplessPlaylist && end > start) {
      try {
        await _activePlayer.removeAudioSourceRange(start, end);
      } catch (_) {}
    }
  }

  void toggleShuffle() {
    state = state.copyWith(isShuffle: !state.isShuffle);
  }

  void cycleLoopMode() {
    final current = state.loopMode;
    final next = current == LoopMode.off
        ? LoopMode.all
        : current == LoopMode.all
            ? LoopMode.one
            : LoopMode.off;
    state = state.copyWith(loopMode: next);
  }

  @override
  void dispose() {
    _cancelCrossfade();
    for (final s in _subs) {
      s.cancel();
    }
    if (_handler == null) {
      _activePlayer.dispose();
    }
    _standbyPlayer.dispose();
    super.dispose();
  }
}

/// Manages real local library tracks (device scan + user-picked local files).
class LibraryNotifier extends StateNotifier<AsyncValue<List<SoraSong>>> {
  final AudioQueryRepository _repo;

  LibraryNotifier(this._repo) : super(const AsyncValue.loading()) {
    scanLibrary();
  }

  Future<void> scanLibrary() async {
    state = const AsyncValue.loading();
    try {
      await _repo.requestPermissions();
      final scanned = await _repo.queryLocalSongs();
      final existingPicked = (state.value ?? [])
          .where((s) => s.id < 0)
          .toList();
      state = AsyncValue.data([...existingPicked, ...scanned]);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<int> pickLocalFiles() async {
    final picked = await _repo.pickLocalAudioFiles();
    if (picked.isEmpty) return 0;
    final current = state.value ?? const <SoraSong>[];
    final existingPaths = current.map((s) => s.data ?? s.title).toSet();
    final uniqueNew = picked
        .where((s) => !existingPaths.contains(s.data ?? s.title))
        .toList();
    state = AsyncValue.data([...uniqueNew, ...current]);
    return uniqueNew.length;
  }
}

/// Persists offline playlists locally with SharedPreferences.
class PlaylistsNotifier extends StateNotifier<List<SoraPlaylist>> {
  static const _storageKey = 'sora_offline_playlists_v1';
  bool _dirty = false;

  PlaylistsNotifier()
      : super(const [
          SoraPlaylist(id: 'favorites', name: 'Favorites', songIds: []),
        ]) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_dirty || !mounted) return;
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        state = decoded
            .map((e) => SoraPlaylist.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(state.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> createPlaylist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _dirty = true;
    final id = 'pl_${DateTime.now().millisecondsSinceEpoch}';
    state = [...state, SoraPlaylist(id: id, name: trimmed, songIds: const [])];
    await _save();
  }

  Future<void> setSongPlaylists(int songId, Set<String> selectedPlaylistIds) async {
    _dirty = true;
    state = state.map((p) {
      final shouldContain = selectedPlaylistIds.contains(p.id);
      final currentlyContains = p.songIds.contains(songId);
      if (shouldContain && !currentlyContains) {
        return p.copyWith(songIds: [...p.songIds, songId]);
      } else if (!shouldContain && currentlyContains) {
        return p.copyWith(songIds: p.songIds.where((id) => id != songId).toList());
      }
      return p;
    }).toList();
    await _save();
  }

  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    _dirty = true;
    state = state.map((p) {
      if (p.id != playlistId) return p;
      if (p.songIds.contains(songId)) return p;
      return p.copyWith(songIds: [...p.songIds, songId]);
    }).toList();
    await _save();
  }

  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    _dirty = true;
    state = state.map((p) {
      if (p.id != playlistId) return p;
      return p.copyWith(
        songIds: p.songIds.where((id) => id != songId).toList(),
      );
    }).toList();
    await _save();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _dirty = true;
    state = state.where((p) => p.id != playlistId).toList();
    await _save();
  }
}

/// Persists recent searches locally.
class RecentSearchesNotifier extends StateNotifier<List<int>> {
  static const _storageKey = 'sora_recent_searches_v1';

  RecentSearchesNotifier() : super(const []) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_storageKey);
      if (list != null) {
        state = list.map(int.tryParse).whereType<int>().toList();
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        state.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  Future<void> addRecent(int songId) async {
    final next = [songId, ...state.where((id) => id != songId)].take(15).toList();
    state = next;
    await _save();
  }

  Future<void> clear() async {
    state = const [];
    await _save();
  }
}

final audioHandlerProvider = Provider<SoraAudioHandler?>((ref) => null);

final audioQueryRepositoryProvider = Provider((ref) => AudioQueryRepository());

final librarySongsProvider =
    StateNotifierProvider<LibraryNotifier, AsyncValue<List<SoraSong>>>((ref) {
  return LibraryNotifier(ref.watch(audioQueryRepositoryProvider));
});

final audioPlayerProvider =
    StateNotifierProvider<AudioPlayerNotifier, AudioPlayerState>((ref) {
  return AudioPlayerNotifier(
    handler: ref.watch(audioHandlerProvider),
    repo: ref.watch(audioQueryRepositoryProvider),
    ref: ref,
  );
});

final playlistsProvider =
    StateNotifierProvider<PlaylistsNotifier, List<SoraPlaylist>>((ref) {
  return PlaylistsNotifier();
});

final recentSearchesProvider =
    StateNotifierProvider<RecentSearchesNotifier, List<int>>((ref) {
  return RecentSearchesNotifier();
});

class QueueNotificationState {
  final String? message;
  final bool visible;

  const QueueNotificationState({this.message, this.visible = false});
}

class QueueNotificationNotifier extends StateNotifier<QueueNotificationState> {
  Timer? _timer;

  QueueNotificationNotifier() : super(const QueueNotificationState());

  void show(String message) {
    _timer?.cancel();
    state = QueueNotificationState(message: message, visible: true);
    _timer = Timer(const Duration(seconds: 10), dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (mounted && state.visible) {
      state = QueueNotificationState(message: state.message, visible: false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final queueNotificationProvider =
    StateNotifierProvider<QueueNotificationNotifier, QueueNotificationState>(
        (ref) {
  return QueueNotificationNotifier();
});
