import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';

/// 12 — Queue (Playing Next) matching pen.dev (nwEmV)
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(audioPlayerProvider);
    final currentSong = playerState.currentSong;
    final upNext = playerState.upNext;

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            // Top Nav Bar: < Back | Playing Next | Clear
            SizedBox(
              height: 30,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Center(
                    child: Text(
                      'Playing Next',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SoraColors.textPrimary,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.chevronLeft,
                            size: 20,
                            color: SoraColors.accentPrimary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Back',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: SoraColors.accentPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: upNext.isEmpty
                          ? null
                          : () => ref
                                .read(audioPlayerProvider.notifier)
                                .clearUpNext(),
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: upNext.isNotEmpty
                              ? SoraColors.accentPrimary
                              : SoraColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Now Playing Card directly below Top Nav (no section heading in nwEmV)
            if (currentSong != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: Row(
                  children: [
                    ArtworkBox(
                      song: currentSong,
                      width: 44,
                      height: 44,
                      borderRadius: 8,
                      iconSize: 18,
                      isPlaying: playerState.isPlaying,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentSong.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: SoraColors.accentPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentSong.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SoraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            // UP NEXT section label
            const Text(
              'UP NEXT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SoraColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),

            if (upNext.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 28,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: const Center(
                  child: Text(
                    'Queue is empty',
                    textAlign: TextAlign.center,
                    style: SoraTheme.artist,
                  ),
                ),
              )
            else
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: upNext.length,
                  onReorderItem: (oldIndex, newIndex) {
                    ref
                        .read(audioPlayerProvider.notifier)
                        .reorderUpNext(oldIndex, newIndex);
                  },
                  proxyDecorator: (child, index, animation) {
                    return Material(
                      color: const Color(0xFF242429),
                      borderRadius: BorderRadius.circular(12),
                      elevation: 6,
                      child: child,
                    );
                  },
                  itemBuilder: (context, i) {
                    final song = upNext[i];
                    final queueIndex = playerState.currentIndex + 1 + i;
                    final isLast = i == upNext.length - 1;

                    return GestureDetector(
                      key: ValueKey('upnext_${queueIndex}_${song.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        ref
                            .read(audioPlayerProvider.notifier)
                            .playAtQueueIndex(queueIndex);
                      },
                      child: Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: !isLast
                              ? const Border(
                                  bottom: BorderSide(
                                    color: SoraColors.divider,
                                    width: 1,
                                  ),
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            ArtworkBox(
                              song: song,
                              width: 44,
                              height: 44,
                              borderRadius: 8,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: SoraColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    song.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SoraColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ReorderableDragStartListener(
                              index: i,
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  LucideIcons.gripVertical,
                                  size: 18,
                                  color: SoraColors.textMuted,
                                ),
                              ),
                            ),
                          ],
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
