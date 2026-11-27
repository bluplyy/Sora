import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';

/// 02 — Now Playing from pen.dev (qWGN8)
/// - Full-bleed album backdrop with adaptive multi-stop gradient scrim
/// - Interactive swipe-down anywhere to dismiss
/// - 3-button centered playback controls + centered Shuffle & Repeat row below
class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  double _dragOffsetY = 0;
  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  int? _lastColorSongId;
  Color _adaptiveBgColor = SoraColors.bgPrimary;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        if (_snapAnimation != null) {
          setState(() => _dragOffsetY = _snapAnimation!.value);
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  Future<void> _updateAdaptiveColor(SoraSong? song) async {
    if (song == null || song.id == _lastColorSongId) return;
    _lastColorSongId = song.id;

    Uint8List? bytes = song.artworkBytes;
    if (bytes == null && song.id > 0) {
      bytes = await ref.read(audioQueryRepositoryProvider).getArtwork(song.id);
    }

    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        setState(() => _adaptiveBgColor = SoraColors.bgPrimary);
      }
      return;
    }

    try {
      final extracted = await _extractBottomDominantColor(bytes);
      if (mounted && _lastColorSongId == song.id) {
        setState(() => _adaptiveBgColor = extracted);
      }
    } catch (_) {
      if (mounted && _lastColorSongId == song.id) {
        setState(() => _adaptiveBgColor = SoraColors.bgPrimary);
      }
    }
  }

  Future<Color> _extractBottomDominantColor(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 48,
      targetHeight: 48,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (byteData == null) return SoraColors.bgPrimary;

    const width = 48;
    const height = 48;
    const startRow = 30;

    double rSum = 0;
    double gSum = 0;
    double bSum = 0;
    int count = 0;

    for (int y = startRow; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final offset = (y * width + x) * 4;
        final r = byteData.getUint8(offset);
        final g = byteData.getUint8(offset + 1);
        final b = byteData.getUint8(offset + 2);
        final a = byteData.getUint8(offset + 3);
        if (a < 128) continue;

        rSum += r;
        gSum += g;
        bSum += b;
        count++;
      }
    }

    if (count == 0) return SoraColors.bgPrimary;

    final avgColor = Color.fromARGB(
      255,
      (rSum / count).round(),
      (gSum / count).round(),
      (bSum / count).round(),
    );

    final hsl = HSLColor.fromColor(avgColor);
    return hsl
        .withLightness(hsl.lightness.clamp(0.10, 0.24))
        .withSaturation((hsl.saturation * 1.1).clamp(0.0, 0.75))
        .toColor();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    _snapController.stop();
    setState(() {
      _dragOffsetY = (_dragOffsetY + details.delta.dy).clamp(0.0, 600.0);
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffsetY > 110 || velocity > 320) {
      Navigator.of(context).pop();
      return;
    }
    _snapAnimation = Tween<double>(begin: _dragOffsetY, end: 0).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(audioPlayerProvider);
    final song = playerState.currentSong;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateAdaptiveColor(song);
    });

    if (song == null) {
      return Scaffold(
        backgroundColor: SoraColors.bgPrimary,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No track playing', style: SoraTheme.artist),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Back to Library',
                    style: TextStyle(
                      color: SoraColors.accentPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final currentMs = playerState.position.inMilliseconds.toDouble();
    final maxMs = playerState.duration.inMilliseconds > 0
        ? playerState.duration.inMilliseconds.toDouble()
        : (song.durationMs > 0 ? song.durationMs.toDouble() : 1.0);
    final progress = (currentMs / maxMs).clamp(0.0, 1.0);
    final remainingMs = (maxMs - currentMs).clamp(0.0, maxMs);

    final bottomDeepColor = Color.lerp(_adaptiveBgColor, const Color(0xFF09090B), 0.35)!;
    final dragRatio = (_dragOffsetY / screenHeight).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _onVerticalDragUpdate,
      onVerticalDragEnd: _onVerticalDragEnd,
      child: Transform.translate(
        offset: Offset(0, _dragOffsetY),
        child: Transform.scale(
          scale: 1.0 - (dragRatio * 0.04),
          alignment: Alignment.topCenter,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_dragOffsetY > 4 ? 28 : 0),
            child: Scaffold(
              backgroundColor: bottomDeepColor,
              body: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                color: bottomDeepColor,
                child: Stack(
                  children: [
                    // 1. Full-Bleed Album Backdrop (top 61%, matching Wg3qK)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: screenHeight * 0.61,
                      child: ArtworkBox(
                        song: song,
                        borderRadius: 0,
                        showBorder: false,
                        iconSize: 72,
                        isPlaying: false,
                      ),
                    ),

                    // 2. Top Subtle Gradient Scrim (ensures grabber & status bar legibility)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 110,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x880D0D0F),
                              Color(0x000D0D0F),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 3. Adaptive Bottom Gradient Scrim (nEvU7: melts artwork into extracted color)
                    Positioned(
                      top: screenHeight * 0.25,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _adaptiveBgColor.withValues(alpha: 0.0),
                              _adaptiveBgColor.withValues(alpha: 0.45),
                              _adaptiveBgColor.withValues(alpha: 0.88),
                              _adaptiveBgColor,
                              bottomDeepColor,
                            ],
                            stops: const [0.0, 0.22, 0.44, 0.60, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // 4. Foreground Player Body (matching qWGN8 -> iaR3V)
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final bodyContent = Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Dismiss grabber pill at top center
                                Center(
                                  child: GestureDetector(
                                    onTap: () => Navigator.of(context).pop(),
                                    child: Container(
                                      margin: const EdgeInsets.only(top: 10),
                                      width: 40,
                                      height: 4.5,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ),

                                if (constraints.maxHeight >= 520)
                                  const Spacer()
                                else
                                  SizedBox(height: screenHeight * 0.22),

                                // Track Info (left-aligned: Title 22px Bold, Artist 16px)
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: SoraColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white.withValues(alpha: 0.68),
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Scrubber Section (5px track + elapsed/remaining timestamps)
                                Column(
                                  children: [
                                    Builder(
                                      builder: (barContext) {
                                        void seekAt(double dx) {
                                          final box = barContext.findRenderObject() as RenderBox?;
                                          if (box == null || box.size.width <= 0) return;
                                          final ratio = (dx / box.size.width).clamp(0.0, 1.0);
                                          ref.read(audioPlayerProvider.notifier).seek(
                                            Duration(milliseconds: (ratio * maxMs).toInt()),
                                          );
                                        }

                                        return GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTapDown: (d) => seekAt(d.localPosition.dx),
                                          onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
                                          child: Container(
                                            height: 20,
                                            alignment: Alignment.center,
                                            child: Container(
                                              height: 5,
                                              width: double.infinity,
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(3),
                                              ),
                                              child: FractionallySizedBox(
                                                alignment: Alignment.centerLeft,
                                                widthFactor: progress,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withValues(alpha: 0.75),
                                                    borderRadius: BorderRadius.circular(3),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          formatDuration(playerState.position),
                                          style: SoraTheme.caption.copyWith(
                                            color: Colors.white.withValues(alpha: 0.65),
                                          ),
                                        ),
                                        Text(
                                          '-${formatMilliseconds(remainingMs.toInt())}',
                                          style: SoraTheme.caption.copyWith(
                                            color: Colors.white.withValues(alpha: 0.65),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 36),

                                // Centered 3 Main Playback Controls (yLhnl in pen.dev)
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 267),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => ref.read(audioPlayerProvider.notifier).previous(),
                                          child: const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.fast_rewind_rounded,
                                              size: 42,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => ref.read(audioPlayerProvider.notifier).togglePlayPause(),
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Icon(
                                              playerState.isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              size: 58,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => ref.read(audioPlayerProvider.notifier).next(),
                                          child: const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.fast_forward_rounded,
                                              size: 42,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 32),

                                // Centered Shuffle & Repeat Row below controls (s4zVi in pen.dev)
                                Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => ref.read(audioPlayerProvider.notifier).toggleShuffle(),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          child: Icon(
                                            LucideIcons.shuffle,
                                            size: 20,
                                            color: playerState.isShuffle
                                                ? SoraColors.accentPrimary
                                                : Colors.white.withValues(alpha: 0.65),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 48),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => ref.read(audioPlayerProvider.notifier).cycleLoopMode(),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          child: Icon(
                                            playerState.loopMode == LoopMode.one
                                                ? LucideIcons.repeat1
                                                : LucideIcons.repeat,
                                            size: 20,
                                            color: playerState.loopMode != LoopMode.off
                                                ? SoraColors.accentPrimary
                                                : Colors.white.withValues(alpha: 0.65),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 44),
                              ],
                            ),
                          );

                          if (constraints.maxHeight >= 520) {
                            return SizedBox(
                              height: constraints.maxHeight,
                              child: bodyContent,
                            );
                          }
                          return SingleChildScrollView(child: bodyContent);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
