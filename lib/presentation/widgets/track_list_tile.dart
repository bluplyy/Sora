import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import 'artwork_box.dart';
import 'track_options_sheet.dart';

/// Track List Item / Default (pE3Gr) & Playlist Track Row from pen.dev
class TrackListTile extends ConsumerWidget {
  final SoraSong song;
  final VoidCallback onTap;
  final int? index;
  final String? titleOverride;
  final bool showDivider;
  final VoidCallback? onRemoveFromPlaylist;

  const TrackListTile({
    super.key,
    required this.song,
    required this.onTap,
    this.index,
    this.titleOverride,
    this.showDivider = true,
    this.onRemoveFromPlaylist,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCurrent = ref.watch(
      audioPlayerProvider.select((s) => s.currentSong?.id == song.id),
    );
    final isSelecting = ref.watch(
      songSelectionProvider.select((s) => s.isNotEmpty),
    );
    final isSelected = ref.watch(
      songSelectionProvider.select((s) => s.contains(song.id)),
    );
    final isNumbered = index != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (isSelecting) {
          ref.read(songSelectionProvider.notifier).toggle(song.id);
        } else {
          onTap();
        }
      },
      onLongPress: () {
        final notifier = ref.read(songSelectionProvider.notifier);
        if (isSelecting) {
          notifier.toggle(song.id);
        } else {
          notifier.startSelection(song.id);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: isNumbered ? 60 : 64,
        padding: EdgeInsets.symmetric(
          vertical: isNumbered ? 6 : 8,
          horizontal: isNumbered ? 4 : (isSelected ? 8 : 0),
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? SoraColors.accentPrimary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: isSelected ? BorderRadius.circular(10) : null,
          border: showDivider && !isSelected
              ? const Border(
                  bottom: BorderSide(color: SoraColors.divider, width: 1),
                )
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isNumbered) ...[
              SizedBox(
                width: 20,
                child: Text(
                  '$index',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isCurrent
                        ? SoraColors.accentPrimary
                        : SoraColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],

            // 48x48 (default) or 44x44 (numbered) Album Thumb
            ArtworkBox(
              song: song,
              width: isNumbered ? 44 : 48,
              height: isNumbered ? 44 : 48,
              borderRadius: 8,
              iconSize: 18,
              isPlaying: isCurrent,
            ),
            SizedBox(width: isNumbered ? 10 : 12),

            // Track Info
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleOverride ?? song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isNumbered ? 15 : 16,
                      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                      color: isCurrent
                          ? SoraColors.accentPrimary
                          : SoraColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: isNumbered ? 2 : 3),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isNumbered ? 12 : 13,
                      fontWeight: FontWeight.w400,
                      color: SoraColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Right Meta Context Menu or Multi-Select Checkbox
            if (isSelecting)
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isSelected
                      ? SoraColors.accentPrimary
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: isSelected
                      ? null
                      : Border.all(color: SoraColors.textMuted, width: 1.5),
                ),
                child: isSelected
                    ? const Icon(
                        LucideIcons.check,
                        size: 13,
                        color: Colors.white,
                      )
                    : null,
              )
            else
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showTrackOptionsSheet(
                  context,
                  ref,
                  song,
                  onRemoveFromPlaylist: onRemoveFromPlaylist,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    LucideIcons.ellipsis,
                    size: isNumbered ? 17 : 18,
                    color: SoraColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
