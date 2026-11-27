import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/song_model.dart';
import '../data/repositories/audio_query_repository.dart';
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
  final AudioQueryRepository? _repo;
  late final AudioPlayer _player;
  final bool _ownsPlayer;

  AudioPlayerNotifier({
    SoraAudioHandler? handler,
    AudioQueryRepository? repo,
  })  : _handler = handler,
        _repo = repo,
        _ownsPlayer = handler == null,
        super(const AudioPlayerState()) {
    _player = handler?.player ?? AudioPlayer();
    if (handler != null) {
      handler.onNextRequested = next;
      handler.onPreviousRequested = previous;
    }
    _initStreams();
  }

  void _initStreams() {
    _player.playerStateStream.listen((playerState) {
      if (!mounted) return;
      state = state.copyWith(isPlaying: playerState.playing);
      if (_ownsPlayer && playerState.processingState == ProcessingState.completed) {
        if (state.loopMode == LoopMode.one) {
          _player.seek(Duration.zero);
          _player.play();
        } else {
          next();
        }
      }
    });

    _player.positionStream.listen((pos) {
      if (!mounted) return;
      state = state.copyWith(position: pos);
    });

    _player.durationStream.listen((dur) {
      if (!mounted) return;
      if (dur != null) {
        state = state.copyWith(duration: dur);
      }
    });
  }

  Future<void> setQueueAndPlay(List<SoraSong> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;
    final safeIdx = initialIndex.clamp(0, songs.length - 1);
    state = state.copyWith(queue: songs, currentIndex: safeIdx);
    await playSong(songs[safeIdx]);
  }

  Future<void> playSong(SoraSong song) async {
    final idx = state.queue.indexWhere((s) => s.id == song.id);
    if (idx != -1) {
      state = state.copyWith(currentIndex: idx);
    } else {
      state = state.copyWith(queue: [song, ...state.queue], currentIndex: 0);
    }

    try {
      if (!kIsWeb && song.data != null && song.data!.isNotEmpty) {
        await _player.setFilePath(song.data!);
      } else if (song.uri != null && song.uri!.isNotEmpty) {
        await _player.setUrl(song.uri!);
      } else {
        return;
      }

      if (_handler != null) {
        Uint8List? art = song.artworkBytes;
        if (art == null && _repo != null && song.id > 0) {
          art = await _repo.getArtwork(song.id);
        }
        await _handler.updateNowPlayingMetadata(song, artworkBytes: art);
      }

      await _player.play();
    } catch (e) {
      debugPrint('Playback error: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (state.currentSong == null) {
      if (state.queue.isNotEmpty) {
        await playSong(state.queue.first);
      }
      return;
    }
    if (state.isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  Future<void> next() async {
    if (state.queue.isEmpty) return;
    if (state.loopMode == LoopMode.one && state.currentSong != null) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }

    int nextIndex;
    if (state.isShuffle && state.queue.length > 1) {
      nextIndex = (state.currentIndex + 1 + DateTime.now().millisecond) %
          state.queue.length;
      if (nextIndex == state.currentIndex) {
        nextIndex = (state.currentIndex + 1) % state.queue.length;
      }
    } else {
      nextIndex = state.currentIndex + 1;
      if (nextIndex >= state.queue.length) {
        if (state.loopMode == LoopMode.all) {
          nextIndex = 0;
        } else {
          await _player.pause();
          await _player.seek(Duration.zero);
          return;
        }
      }
    }
    await playSong(state.queue[nextIndex]);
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
    await playSong(state.queue[prevIndex]);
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
    if (_ownsPlayer) {
      _player.dispose();
    }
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

  PlaylistsNotifier() : super(const []) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        state = decoded
            .map((e) => SoraPlaylist.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        state = const [
          SoraPlaylist(id: 'favorites', name: 'Favorites', songIds: []),
        ];
      }
    } catch (_) {
      state = const [
        SoraPlaylist(id: 'favorites', name: 'Favorites', songIds: []),
      ];
    }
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
    final id = 'pl_${DateTime.now().millisecondsSinceEpoch}';
    state = [...state, SoraPlaylist(id: id, name: trimmed, songIds: const [])];
    await _save();
  }

  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    state = state.map((p) {
      if (p.id != playlistId) return p;
      if (p.songIds.contains(songId)) return p;
      return p.copyWith(songIds: [...p.songIds, songId]);
    }).toList();
    await _save();
  }

  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    state = state.map((p) {
      if (p.id != playlistId) return p;
      return p.copyWith(
        songIds: p.songIds.where((id) => id != songId).toList(),
      );
    }).toList();
    await _save();
  }

  Future<void> deletePlaylist(String playlistId) async {
    state = state.where((p) => p.id != playlistId).toList();
    await _save();
  }
}

/// Persists recent searches locally (only tracks the user actually searched & tapped).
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
