import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../data/models/song_model.dart';

/// Bridges active AudioPlayer with Android/iOS MediaSession, Notification Shade,
/// Lockscreen, Dynamic Island / Live Capsule, and Sora Home Screen Widget.
class SoraAudioHandler extends BaseAudioHandler with SeekHandler {
  AudioPlayer _activePlayer = AudioPlayer();
  static const MethodChannel _widgetChannel = MethodChannel('com.sora.player/widget');

  VoidCallback? onNextRequested;
  VoidCallback? onPreviousRequested;
  VoidCallback? onTogglePlayPauseRequested;
  ValueChanged<Duration>? onSeekRequested;

  SoraSong? _currentSong;

  AudioPlayer get activePlayer => _activePlayer;

  SoraAudioHandler() {
    _initSession();
  }

  Future<void> _initSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('AudioSession configure error: $e');
    }
  }

  void bindPlayer(AudioPlayer player) {
    _activePlayer = player;
  }

  void broadcastState({
    required bool playing,
    required ProcessingState processingState,
    required Duration position,
    required Duration bufferedPosition,
    required double speed,
  }) {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[processingState]!,
        playing: playing,
        updatePosition: position,
        bufferedPosition: bufferedPosition,
        speed: speed,
      ),
    );
    _syncHomeWidget(playing: playing);
  }

  Future<void> updateNowPlayingMetadata(SoraSong song, {Uint8List? artworkBytes}) async {
    _currentSong = song;
    Uri? artUri;

    if (!kIsWeb && artworkBytes != null && artworkBytes.isNotEmpty) {
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/sora_art_${song.id}.jpg');
        if (!await file.exists()) {
          await file.writeAsBytes(artworkBytes, flush: true);
        }
        artUri = Uri.file(file.path);
      } catch (e) {
        debugPrint('Artwork temp file error: $e');
      }
    }

    mediaItem.add(
      MediaItem(
        id: song.data ?? song.uri ?? song.id.toString(),
        title: song.title,
        artist: song.artist,
        album: song.album,
        duration: song.durationMs > 0
            ? Duration(milliseconds: song.durationMs)
            : _activePlayer.duration,
        artUri: artUri,
      ),
    );

    await _syncHomeWidget(playing: _activePlayer.playing);
  }

  Future<void> _syncHomeWidget({required bool playing}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final song = _currentSong;
    try {
      await _widgetChannel.invokeMethod('updateWidget', {
        'title': song?.title ?? 'Sora',
        'artist': song?.artist ?? 'Tap to play local music',
        'isPlaying': playing,
      });
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    onTogglePlayPauseRequested?.call();
  }

  @override
  Future<void> pause() async {
    onTogglePlayPauseRequested?.call();
  }

  @override
  Future<void> seek(Duration position) async {
    onSeekRequested?.call(position);
  }

  @override
  Future<void> skipToNext() async {
    onNextRequested?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onPreviousRequested?.call();
  }

  @override
  Future<void> stop() async {
    await _activePlayer.stop();
    await _syncHomeWidget(playing: false);
    await super.stop();
  }
}
