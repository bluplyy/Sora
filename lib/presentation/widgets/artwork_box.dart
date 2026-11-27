import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';

/// Displays real embedded album artwork from the local audio file without flickering.
/// Checks synchronous cache first, and keeps any async future stable across rebuilds.
class ArtworkBox extends ConsumerStatefulWidget {
  final SoraSong? song;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showBorder;
  final double iconSize;
  final bool isPlaying;

  const ArtworkBox({
    super.key,
    required this.song,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.showBorder = true,
    this.iconSize = 20,
    this.isPlaying = false,
  });

  @override
  ConsumerState<ArtworkBox> createState() => _ArtworkBoxState();
}

class _ArtworkBoxState extends ConsumerState<ArtworkBox> {
  Future<Uint8List?>? _artworkFuture;
  int? _loadedSongId;

  @override
  void initState() {
    super.initState();
    _syncArtworkFuture();
  }

  @override
  void didUpdateWidget(covariant ArtworkBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song?.id != widget.song?.id) {
      _syncArtworkFuture();
    }
  }

  void _syncArtworkFuture() {
    final s = widget.song;
    if (s == null || s.artworkBytes != null || s.id <= 0) {
      _artworkFuture = null;
      _loadedSongId = s?.id;
      return;
    }

    final repo = ref.read(audioQueryRepositoryProvider);
    if (repo.hasCachedArtwork(s.id)) {
      _artworkFuture = null;
      _loadedSongId = s.id;
      return;
    }

    if (_loadedSongId != s.id || _artworkFuture == null) {
      _loadedSongId = s.id;
      _artworkFuture = repo.getArtwork(s.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.song;
    final repo = ref.read(audioQueryRepositoryProvider);
    final Uint8List? syncBytes = s == null
        ? null
        : (s.artworkBytes ?? repo.getCachedArtwork(s.id));

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: SoraColors.surfaceCard,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: widget.showBorder
              ? Border.all(color: SoraColors.glassBorder, width: 1)
              : null,
        ),
        child: s == null
            ? _placeholder()
            : syncBytes != null && syncBytes.isNotEmpty
                ? Image.memory(
                    syncBytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => _placeholder(),
                  )
                : _artworkFuture == null
                    ? _placeholder()
                    : FutureBuilder<Uint8List?>(
                        future: _artworkFuture,
                        builder: (context, snapshot) {
                          final bytes = snapshot.data;
                          if (bytes != null && bytes.isNotEmpty) {
                            return Image.memory(
                              bytes,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => _placeholder(),
                            );
                          }
                          return _placeholder();
                        },
                      ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF222228),
            Color(0xFF141418),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          LucideIcons.disc3,
          size: widget.iconSize,
          color: widget.isPlaying
              ? SoraColors.accentPrimary
              : SoraColors.textMuted,
        ),
      ),
    );
  }
}
