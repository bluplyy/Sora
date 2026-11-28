import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../../logic/audio_settings_notifier.dart';
import '../widgets/artwork_box.dart';
import '../widgets/track_options_sheet.dart';
import 'queue_screen.dart';
import 'settings_screen.dart';

/// 02 — Now Playing from pen.dev (qWGN8)
/// - Hero Album Artwork card (cornerRadius 20, glass-border)
/// - Animated Mesh Gradient background derived from the active song's artwork colors
/// - Interactive swipe-down anywhere to dismiss
/// - Centered 3-button playback controls + Shuffle & Repeat row below
class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen>
    with TickerProviderStateMixin {
  double _dragOffsetY = 0;
  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  late final AnimationController _meshController;

  int? _lastColorSongId;
  List<Color> _meshColors = _defaultMeshColors;

  static const List<Color> _defaultMeshColors = [
    Color(0xFF1F1622),
    Color(0xFF141824),
    Color(0xFF241219),
    Color(0xFF111216),
  ];

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 240),
        )..addListener(() {
          if (_snapAnimation != null) {
            setState(() => _dragOffsetY = _snapAnimation!.value);
          }
        });

    _meshController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 38),
    )..repeat();
  }

  @override
  void dispose() {
    _snapController.dispose();
    _meshController.dispose();
    super.dispose();
  }

  Future<void> _updateArtworkPalette(SoraSong? song) async {
    if (song == null || song.id == _lastColorSongId) return;
    _lastColorSongId = song.id;

    Uint8List? bytes = song.artworkBytes;
    if (bytes == null && song.id > 0) {
      bytes = await ref.read(audioQueryRepositoryProvider).getArtwork(song.id);
    }

    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        setState(() => _meshColors = _defaultMeshColors);
      }
      return;
    }

    try {
      final palette = await _extractQuadrantPalette(bytes);
      if (mounted && _lastColorSongId == song.id) {
        setState(() => _meshColors = palette);
      }
    } catch (_) {
      if (mounted && _lastColorSongId == song.id) {
        setState(() => _meshColors = _defaultMeshColors);
      }
    }
  }

  /// Extracts 4 distinct rich colors from the 4 quadrants of the album artwork
  /// to feed the Apple Music-style Animated Mesh Gradient.
  Future<List<Color>> _extractQuadrantPalette(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 48,
      targetHeight: 48,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (byteData == null) return _defaultMeshColors;

    const size = 48;
    const half = 24;

    Color sampleRegion(int x0, int y0, int x1, int y1) {
      double r = 0, g = 0, b = 0;
      int count = 0;
      for (int y = y0; y < y1; y++) {
        for (int x = x0; x < x1; x++) {
          final offset = (y * size + x) * 4;
          final a = byteData.getUint8(offset + 3);
          if (a < 128) continue;
          r += byteData.getUint8(offset);
          g += byteData.getUint8(offset + 1);
          b += byteData.getUint8(offset + 2);
          count++;
        }
      }
      if (count == 0) return const Color(0xFF1A1A20);
      final raw = Color.fromARGB(
        255,
        (r / count).round(),
        (g / count).round(),
        (b / count).round(),
      );
      final hsl = HSLColor.fromColor(raw);
      return hsl
          .withLightness(hsl.lightness.clamp(0.16, 0.34))
          .withSaturation((hsl.saturation * 1.2).clamp(0.18, 0.85))
          .toColor();
    }

    return [
      sampleRegion(0, 0, half, half),
      sampleRegion(half, 0, size, half),
      sampleRegion(0, half, half, size),
      sampleRegion(half, half, size, size),
    ];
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
    final settings = ref.watch(audioSettingsProvider);
    final song = playerState.currentSong;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateArtworkPalette(song);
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

    final screenSize = MediaQuery.of(context).size;
    final currentMs = playerState.position.inMilliseconds.toDouble();
    final maxMs = playerState.duration.inMilliseconds > 0
        ? playerState.duration.inMilliseconds.toDouble()
        : (song.durationMs > 0 ? song.durationMs.toDouble() : 1.0);
    final progress = (currentMs / maxMs).clamp(0.0, 1.0);
    final remainingMs = (maxMs - currentMs).clamp(0.0, maxMs);
    final bottomDeepColor = Color.lerp(
      _meshColors.first,
      const Color(0xFF0A0A0C),
      0.7,
    )!;
    final dragRatio = (_dragOffsetY / screenSize.height).clamp(0.0, 1.0);
    final sheetContentOpacity = (1.0 - dragRatio * 1.4).clamp(0.15, 1.0);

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
              backgroundColor: Colors.transparent,
              body: Stack(
                children: [
                  // 1. Animated Mesh Gradient Background (fades smoothly during drag-down)
                  Positioned.fill(
                    child: Opacity(
                      opacity: sheetContentOpacity,
                      child: ColoredBox(
                        color: bottomDeepColor,
                        child: AnimatedBuilder(
                          animation: _meshController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: _MeshGradientPainter(
                                t: _meshController.value,
                                colors: _meshColors,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // 2. Subtle dark legibility scrim over mesh gradient
                  Positioned.fill(
                    child: Opacity(
                      opacity: sheetContentOpacity,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x260A0A0D),
                              Color(0x400A0A0D),
                              Color(0x8C08080B),
                            ],
                            stops: [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. Foreground Player Body (matching qWGN8 -> iaR3V)
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final artSize = math
                            .min(
                              constraints.maxWidth - 48,
                              constraints.maxHeight * 0.39,
                            )
                            .clamp(140.0, 360.0);

                        final bodyContent = Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Dismiss grabber pill at top center
                              Center(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 8,
                                    ),
                                    child: Container(
                                      width: 40,
                                      height: 4.5,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.42,
                                        ),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const Spacer(),

                              // Hero Album Artwork Card (morphs smoothly to/from Mini-Player thumbnail)
                              Center(
                                child: AnimatedScale(
                                  scale: playerState.isPlaying ? 1.0 : 0.94,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                  child: SizedBox(
                                    width: artSize,
                                    height: artSize,
                                    child: Hero(
                                      tag: 'sora_now_playing_artwork',
                                      createRectTween: (begin, end) =>
                                          RectTween(begin: begin, end: end),
                                      flightShuttleBuilder:
                                          (
                                            flightContext,
                                            animation,
                                            flightDirection,
                                            fromHeroContext,
                                            toHeroContext,
                                          ) {
                                            final shuttleArtwork = ArtworkBox(
                                              song: song,
                                              borderRadius: 0,
                                              showBorder: false,
                                              iconSize: 40,
                                              isPlaying: false,
                                            );
                                            return AnimatedBuilder(
                                              animation: animation,
                                              child: shuttleArtwork,
                                              builder: (_, child) {
                                                final radius =
                                                    ui.lerpDouble(
                                                      8,
                                                      20,
                                                      animation.value,
                                                    ) ??
                                                    16;
                                                return ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        radius,
                                                      ),
                                                  child: child,
                                                );
                                              },
                                            );
                                          },
                                      child: ArtworkBox(
                                        song: song,
                                        width: artSize,
                                        height: artSize,
                                        borderRadius: 20,
                                        showBorder: false,
                                        iconSize: 64,
                                        isPlaying: false,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const Spacer(),

                              // Track Info & Controls fade smoothly during drag-down while Hero artwork stays solid
                              Opacity(
                                opacity: sheetContentOpacity,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Track Info & Queue Icon (DFOZ5 / gJqSL in pen.dev)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onLongPress: () =>
                                                showTrackOptionsSheet(
                                              context,
                                              ref,
                                              song,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  song.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.3,
                                                    color:
                                                        SoraColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  song.artist,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w400,
                                                    color: Colors.white
                                                        .withValues(
                                                          alpha: 0.68,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const QueueScreen(),
                                              ),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 6,
                                              top: 6,
                                              bottom: 2,
                                            ),
                                            child: Icon(
                                              LucideIcons.listEnd,
                                              size: 22,
                                              color: Colors.white.withValues(
                                                alpha: 0.68,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 16),

                                    // Scrubber Section (5px track + elapsed/remaining timestamps)
                                    Column(
                                      children: [
                                        Builder(
                                          builder: (barContext) {
                                            void seekAt(double dx) {
                                              final box =
                                                  barContext.findRenderObject()
                                                      as RenderBox?;
                                              if (box == null ||
                                                  box.size.width <= 0) {
                                                return;
                                              }
                                              final ratio =
                                                  (dx / box.size.width).clamp(
                                                    0.0,
                                                    1.0,
                                                  );
                                              ref
                                                  .read(
                                                    audioPlayerProvider
                                                        .notifier,
                                                  )
                                                  .seek(
                                                    Duration(
                                                      milliseconds:
                                                          (ratio * maxMs)
                                                              .toInt(),
                                                    ),
                                                  );
                                            }

                                            return GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTapDown: (d) =>
                                                  seekAt(d.localPosition.dx),
                                              onHorizontalDragUpdate: (d) =>
                                                  seekAt(d.localPosition.dx),
                                              child: Container(
                                                height: 20,
                                                alignment: Alignment.center,
                                                child: Container(
                                                  height: 5,
                                                  width: double.infinity,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withValues(
                                                          alpha: 0.18,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          3,
                                                        ),
                                                  ),
                                                  child: FractionallySizedBox(
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    widthFactor: progress,
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                              alpha: 0.8,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              3,
                                                            ),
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
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              formatDuration(
                                                playerState.position,
                                              ),
                                              style: SoraTheme.caption.copyWith(
                                                color: Colors.white.withValues(
                                                  alpha: 0.65,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '-${formatMilliseconds(remainingMs.toInt())}',
                                              style: SoraTheme.caption.copyWith(
                                                color: Colors.white.withValues(
                                                  alpha: 0.65,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 30),

                                    // Centered 3 Main Playback Controls (+40% size)
                                    Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 310,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => ref
                                                  .read(
                                                    audioPlayerProvider
                                                        .notifier,
                                                  )
                                                  .previous(),
                                              child: const Padding(
                                                padding: EdgeInsets.all(6),
                                                child: Icon(
                                                  Icons.fast_rewind_rounded,
                                                  size: 59,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => ref
                                                  .read(
                                                    audioPlayerProvider
                                                        .notifier,
                                                  )
                                                  .togglePlayPause(),
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  6,
                                                ),
                                                child: Icon(
                                                  playerState.isPlaying
                                                      ? Icons.pause_rounded
                                                      : Icons
                                                            .play_arrow_rounded,
                                                  size: 81,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => ref
                                                  .read(
                                                    audioPlayerProvider
                                                        .notifier,
                                                  )
                                                  .next(),
                                              child: const Padding(
                                                padding: EdgeInsets.all(6),
                                                child: Icon(
                                                  Icons.fast_forward_rounded,
                                                  size: 59,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    // Centered Shuffle, Crossfade & Repeat Row below controls (s4zVi in pen.dev)
                                    Center(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => ref
                                                .read(
                                                  audioPlayerProvider.notifier,
                                                )
                                                .toggleShuffle(),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 8,
                                                  ),
                                              child: Icon(
                                                LucideIcons.shuffle,
                                                size: 20,
                                                color: playerState.isShuffle
                                                    ? SoraColors.accentPrimary
                                                    : Colors.white.withValues(
                                                        alpha: 0.65,
                                                      ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 36),
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              final next =
                                                  !settings.crossfadeEnabled;
                                              ref
                                                  .read(
                                                    audioSettingsProvider
                                                        .notifier,
                                                  )
                                                  .setCrossfadeEnabled(next);
                                              if (next &&
                                                  settings.crossfadeSeconds ==
                                                      0) {
                                                ref
                                                    .read(
                                                      audioSettingsProvider
                                                          .notifier,
                                                    )
                                                    .setCrossfadeSeconds(5);
                                              }
                                            },
                                            onLongPress: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const SettingsScreen(),
                                                ),
                                              );
                                            },
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 8,
                                                  ),
                                              child: Icon(
                                                LucideIcons.audioWaveform,
                                                size: 20,
                                                color: settings.crossfadeEnabled
                                                    ? SoraColors.accentPrimary
                                                    : Colors.white.withValues(
                                                        alpha: 0.65,
                                                      ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 36),
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => ref
                                                .read(
                                                  audioPlayerProvider.notifier,
                                                )
                                                .cycleLoopMode(),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 8,
                                                  ),
                                              child: Icon(
                                                playerState.loopMode ==
                                                        LoopMode.one
                                                    ? LucideIcons.repeat1
                                                    : LucideIcons.repeat,
                                                size: 20,
                                                color:
                                                    playerState.loopMode !=
                                                        LoopMode.off
                                                    ? SoraColors.accentPrimary
                                                    : Colors.white.withValues(
                                                        alpha: 0.65,
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 36),
                            ],
                          ),
                        );

                        return SizedBox(
                          height: constraints.maxHeight,
                          child: bodyContent,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a smooth, drifting 4-node organic mesh gradient.
class _MeshGradientPainter extends CustomPainter {
  final double t;
  final List<Color> colors;

  const _MeshGradientPainter({required this.t, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A0A0D),
    );

    final angle = t * 2 * math.pi;
    final w = size.width;
    final h = size.height;
    final maxDim = math.max(w, h);

    final nodes = [
      (
        Offset(
          w * (0.28 + 0.16 * math.cos(angle)),
          h * (0.22 + 0.12 * math.sin(angle)),
        ),
        colors[0],
        maxDim * 1.05,
      ),
      (
        Offset(
          w * (0.74 + 0.14 * math.sin(angle * 0.8 + 1.4)),
          h * (0.30 + 0.14 * math.cos(angle * 0.9)),
        ),
        colors[1],
        maxDim * 1.0,
      ),
      (
        Offset(
          w * (0.30 + 0.18 * math.sin(angle * 0.7 + 2.6)),
          h * (0.68 + 0.13 * math.cos(angle * 0.75 + 0.7)),
        ),
        colors[2],
        maxDim * 1.12,
      ),
      (
        Offset(
          w * (0.74 + 0.15 * math.cos(angle * 0.9 + 3.2)),
          h * (0.76 + 0.12 * math.sin(angle * 0.85 + 1.8)),
        ),
        colors[3],
        maxDim * 1.05,
      ),
    ];

    for (final (center, color, radius) in nodes) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.78),
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.38, 0.72, 1.0],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MeshGradientPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.colors != colors;
  }
}
