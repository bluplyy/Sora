import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../core/utils/formatters.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';
import '../widgets/quality_badge.dart';

/// 02 — Now Playing from pen.dev (qWGN8)
/// Full-bleed album backdrop + bottom gradient fade + left-aligned title/artist + sleek scrubber + clean controls
class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(audioPlayerProvider);
    final song = playerState.currentSong;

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
                    style: TextStyle(color: SoraColors.accentPrimary, fontWeight: FontWeight.w600),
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

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: GestureDetector(
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null && details.primaryVelocity! > 260) {
            Navigator.of(context).pop();
          }
        },
        child: Stack(
          children: [
            // Full-Bleed Album Backdrop (top 61% of viewport)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.61,
              child: ArtworkBox(
                song: song,
                borderRadius: 0,
                showBorder: false,
                iconSize: 80,
                isPlaying: playerState.isPlaying,
              ),
            ),

            // Artwork Bottom Fade Gradient (290px tall overlapping into bottom black)
            Positioned(
              top: screenHeight * 0.29,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x000D0D0F),
                      Color(0xB30D0D0F),
                      Color(0xFF0D0D0F),
                    ],
                    stops: [0.0, 0.32, 0.56],
                  ),
                ),
              ),
            ),

            // Foreground Player Body (responsive across all screen heights)
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Subtle dismiss grabber pill at top center
                              Center(
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Container(
                                    margin: const EdgeInsets.only(top: 8),
                                    width: 38,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),

                              const Spacer(),
                              SizedBox(height: screenHeight * 0.25),

                              // Track Info (left-aligned: Song Title 22px Bold, Artist 16px)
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
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  color: SoraColors.textSecondary,
                                ),
                              ),

                              const SizedBox(height: 28),

                              // Sleek Scrubber Section (height 5 track bar matching DxHar)
                              Column(
                                children: [
                                  LayoutBuilder(
                                    builder: (context, scrubberConstraints) {
                                      void seekAt(double dx) {
                                        final ratio = (dx / scrubberConstraints.maxWidth).clamp(0.0, 1.0);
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
                                              color: SoraColors.divider,
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                            child: FractionallySizedBox(
                                              alignment: Alignment.centerLeft,
                                              widthFactor: progress,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: SoraColors.scrubberActive,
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
                                        style: SoraTheme.caption,
                                      ),
                                      QualityPillBadge(label: song.audioFormatBadge),
                                      Text(
                                        '-${formatMilliseconds(remainingMs.toInt())}',
                                        style: SoraTheme.caption,
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 32),

                              // Playback Controls: Shuffle, Rewind, Play/Pause, Fast-Forward, Repeat
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => ref.read(audioPlayerProvider.notifier).toggleShuffle(),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Icon(
                                          LucideIcons.shuffle,
                                          size: 20,
                                          color: playerState.isShuffle
                                              ? SoraColors.accentPrimary
                                              : SoraColors.textSecondary,
                                        ),
                                      ),
                                    ),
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
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => ref.read(audioPlayerProvider.notifier).cycleLoopMode(),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Icon(
                                          playerState.loopMode == LoopMode.one
                                              ? LucideIcons.repeat1
                                              : LucideIcons.repeat,
                                          size: 20,
                                          color: playerState.loopMode != LoopMode.off
                                              ? SoraColors.accentPrimary
                                              : SoraColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
