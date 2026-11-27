import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/sora_colors.dart';
import '../../logic/audio_player_notifier.dart';
import '../screens/now_playing_screen.dart';
import 'artwork_box.dart';

/// Floating Mini-Player (xB5cn) from pen.dev
/// Floating dark translucent blur capsule with Hero artwork morph to NowPlayingScreen
class MiniPlayerWidget extends ConsumerWidget {
  const MiniPlayerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(audioPlayerProvider);
    final currentSong = playerState.currentSong;

    if (currentSong == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          PageRouteBuilder(
            opaque: false,
            barrierColor: Colors.transparent,
            transitionDuration: const Duration(milliseconds: 380),
            reverseTransitionDuration: const Duration(milliseconds: 360),
            pageBuilder: (_, _, _) => const NowPlayingScreen(),
            transitionsBuilder: (_, anim, _, child) {
              final curved = CurvedAnimation(
                parent: anim,
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                reverseCurve: const Cubic(0.32, 0.0, 0.24, 1.0),
              );
              return FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.06),
                    end: Offset.zero,
                  ).animate(curved),
                  child: child,
                ),
              );
            },
          ),
        );
      },
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(31),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              offset: Offset(0, 10),
              blurRadius: 24,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(31),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: SoraColors.glassDark,
                borderRadius: BorderRadius.circular(31),
                border: Border.all(color: SoraColors.glassBorder, width: 1),
              ),
              child: Row(
                children: [
                  // 36x36 Mini Album Art with Hero tag for morph transition
                  Hero(
                    tag: 'sora_now_playing_artwork',
                    createRectTween: (begin, end) => RectTween(begin: begin, end: end),
                    child: ArtworkBox(
                      song: currentSong,
                      width: 36,
                      height: 36,
                      borderRadius: 8,
                      showBorder: false,
                      iconSize: 16,
                      isPlaying: playerState.isPlaying,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title & Artist
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentSong.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SoraColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          currentSong.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: SoraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Mini Controls
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ref.read(audioPlayerProvider.notifier).togglePlayPause(),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            playerState.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 26,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ref.read(audioPlayerProvider.notifier).next(),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.fast_forward_rounded,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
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
