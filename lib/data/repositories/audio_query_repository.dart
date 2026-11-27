import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/song_model.dart';

class AudioQueryRepository {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final Map<int, Uint8List?> _artworkCache = {};

  Future<bool> requestPermissions() async {
    if (kIsWeb) return true;
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return true;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      await Permission.notification.request();
    }

    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted) return true;
    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  }

  /// Queries ONLY real local audio files from device storage.
  /// Never returns sample/hardcoded tracks.
  Future<List<SoraSong>> queryLocalSongs() async {
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux) {
      return const [];
    }

    try {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.DATE_ADDED,
        orderType: OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
      );

      return songs
          .where((s) => (s.isMusic ?? true) && (s.duration ?? 0) > 0)
          .map((s) {
        final path = s.data;
        final ext = s.fileExtension.isNotEmpty
            ? s.fileExtension
            : (path.contains('.') ? path.split('.').last : 'mp3');

        return SoraSong(
          id: s.id,
          title: s.title.isNotEmpty ? s.title : 'Unknown Title',
          artist: (s.artist != null && s.artist != '<unknown>')
              ? s.artist!
              : 'Unknown Artist',
          album: (s.album != null && s.album != '<unknown>')
              ? s.album!
              : 'Unknown Album',
          durationMs: s.duration ?? 0,
          uri: s.uri,
          data: s.data,
          extension: ext,
          size: s.size,
          dateAdded: s.dateAdded,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error querying local audio: $e');
      return const [];
    }
  }

  /// Synchronous lookup so widgets with cached artwork render immediately without FutureBuilder flicker.
  bool hasCachedArtwork(int songId) => _artworkCache.containsKey(songId);
  Uint8List? getCachedArtwork(int songId) => _artworkCache[songId];

  /// Fetches real embedded album artwork bytes from the local audio file.
  Future<Uint8List?> getArtwork(int songId) async {
    if (kIsWeb || songId <= 0) return null;
    if (_artworkCache.containsKey(songId)) {
      return _artworkCache[songId];
    }
    try {
      final bytes = await _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 512,
        quality: 90,
      );
      _artworkCache[songId] = bytes;
      return bytes;
    } catch (_) {
      _artworkCache[songId] = null;
      return null;
    }
  }

  /// Lets the user pick real local audio files from device/computer storage (offline).
  Future<List<SoraSong>> pickLocalAudioFiles() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.audio,
      );
      if (files.isEmpty) return const [];

      final picked = <SoraSong>[];
      int counter = DateTime.now().millisecondsSinceEpoch;

      for (final file in files) {
        final name = file.name;
        final dotIdx = name.lastIndexOf('.');
        final baseName = dotIdx > 0 ? name.substring(0, dotIdx) : name;
        final ext = file.extension ?? (dotIdx > 0 ? name.substring(dotIdx + 1) : 'mp3');

        String? uri;
        String? path;

        if (kIsWeb) {
          final bytes = await file.readAsBytes();
          final mime = _mimeForExtension(ext);
          uri = Uri.dataFromBytes(bytes, mimeType: mime).toString();
        } else {
          path = file.path;
          uri = file.uri.toString();
        }

        final fileSize = file.lengthSync() ?? await file.length();

        if (path != null || uri.isNotEmpty) {
          picked.add(
            SoraSong(
              id: -(++counter),
              title: baseName,
              artist: 'Local Audio',
              album: 'Local Files',
              durationMs: 0,
              uri: uri,
              data: path,
              extension: ext,
              size: fileSize,
              dateAdded: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            ),
          );
        }
      }
      return picked;
    } catch (e) {
      debugPrint('Error picking local audio files: $e');
      return const [];
    }
  }

  String _mimeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'flac':
        return 'audio/flac';
      case 'wav':
        return 'audio/wav';
      case 'm4a':
      case 'aac':
        return 'audio/mp4';
      case 'ogg':
        return 'audio/ogg';
      default:
        return 'audio/mpeg';
    }
  }
}
