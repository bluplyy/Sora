import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';

/// Displays real embedded album artwork edge-to-edge without dark edge bleed or flickering.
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
    this.showBorder = false,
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

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        clipBehavior: Clip.antiAlias,
        child: s == null
            ? _placeholder()
            : syncBytes != null && syncBytes.isNotEmpty
                ? _buildImage(syncBytes)
                : _artworkFuture == null
                    ? _placeholder()
                    : FutureBuilder<Uint8List?>(
                        future: _artworkFuture,
                        builder: (context, snapshot) {
                          final bytes = snapshot.data;
                          if (bytes != null && bytes.isNotEmpty) {
                            return _buildImage(bytes);
                          }
                          return _placeholder();
                        },
                      ),
      ),
    );
  }

  Widget _buildImage(Uint8List bytes) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final int? targetCacheWidth =
        (widget.width != null && widget.width!.isFinite)
            ? (widget.width! * dpr).round().clamp(32, 1024)
            : null;
    final isThumb = widget.width != null && widget.width! <= 64;

    return Image.memory(
      bytes,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      cacheWidth: targetCacheWidth,
      filterQuality: isThumb ? FilterQuality.low : FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF222228),
            Color(0xFF141418),
          ],
        ),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: widget.showBorder
            ? Border.all(color: SoraColors.glassBorder, width: 1)
            : null,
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
