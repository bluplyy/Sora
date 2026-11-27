import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';

/// Displays real embedded album artwork from the local audio file,
/// or a clean dark surface placeholder if the track has no cover art.
class ArtworkBox extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final s = song;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: SoraColors.surfaceCard,
          borderRadius: BorderRadius.circular(borderRadius),
          border: showBorder
              ? Border.all(color: SoraColors.glassBorder, width: 1)
              : null,
        ),
        child: s == null
            ? _placeholder()
            : s.artworkBytes != null
                ? Image.memory(
                    s.artworkBytes!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _placeholder(),
                  )
                : FutureBuilder<Uint8List?>(
                    future: ref.read(audioQueryRepositoryProvider).getArtwork(s.id),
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
          size: iconSize,
          color: isPlaying ? SoraColors.accentPrimary : SoraColors.textMuted,
        ),
      ),
    );
  }
}
