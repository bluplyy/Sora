import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../data/models/song_model.dart';

/// Bridges just_audio with Android/iOS MediaSession, Notification Shade,
/// Lockscreen, Dynamic Island / Live Capsule, and Sora Home Screen Widget.
class SoraAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer player = AudioPlayer();
  static const MethodChannel _widgetChannel = MethodChannel('com.sora.player/widget');

  VoidCallback? onNextRequested;
  VoidCallback? onPreviousRequested;

  SoraSong? _currentSong;

  SoraAudioHandler() {
    _init();
  }

  Future<void> _init() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('AudioSession configure error: $e');
    }

    player.playbackEventStream.listen(_broadcastPlaybackState);
    player.playerStateStream.listen((state) {
      _broadcastPlaybackState(player.playbackEvent);
      _syncHomeWidget();
      if (state.processingState == ProcessingState.completed) {
        onNextRequested?.call();
      }
    });
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    final playing = player.playing;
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
        }[player.processingState]!,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
      ),
    );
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
            : player.duration,
        artUri: artUri,
      ),
    );

    await _syncHomeWidget();
  }

  Future<void> _syncHomeWidget() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final song = _currentSong;
    try {
      await _widgetChannel.invokeMethod('updateWidget', {
        'title': song?.title ?? 'Sora',
        'artist': song?.artist ?? 'Tap to play local music',
        'isPlaying': player.playing,
      });
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    await player.play();
  }

  @override
  Future<void> pause() async {
    await player.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    await player.seek(position);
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
    await player.stop();
    await _syncHomeWidget();
    await super.stop();
  }
}
