import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import 'artwork_box.dart';
import 'quality_badge.dart';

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
    final playerState = ref.watch(audioPlayerProvider);
    final isCurrent = playerState.currentSong?.id == song.id;
    final isNumbered = index != null;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: isNumbered ? 60 : 64,
        padding: EdgeInsets.symmetric(
          vertical: isNumbered ? 6 : 8,
          horizontal: isNumbered ? 4 : 0,
        ),
        decoration: BoxDecoration(
          border: showDivider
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
                      fontWeight: isCurrent
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isCurrent
                          ? SoraColors.accentPrimary
                          : SoraColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: isNumbered ? 2 : 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isNumbered ? 12 : 13,
                            fontWeight: FontWeight.w400,
                            color: SoraColors.textSecondary,
                          ),
                        ),
                      ),
                      SizedBox(width: isNumbered ? 6 : 8),
                      AudioFormatBadge(label: song.audioFormatBadge),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Right Meta Context Menu
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showTrackOptions(context, ref),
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

  void _showTrackOptions(BuildContext context, WidgetRef ref) {
    final playlists = ref.read(playlistsProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: SoraColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ArtworkBox(song: song, width: 44, height: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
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
                          Text(
                            '${song.artist} • ${song.audioFormatBadge} • ${formatMilliseconds(song.durationMs)}',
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
                const SizedBox(height: 12),
                const Divider(color: SoraColors.divider),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.play, color: SoraColors.textPrimary, size: 19),
                  title: const Text('Play Now', style: TextStyle(color: SoraColors.textPrimary, fontSize: 15)),
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(audioPlayerProvider.notifier).playSong(song);
                  },
                ),
                ...playlists.map((pl) {
                  final alreadyIn = pl.songIds.contains(song.id);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      alreadyIn ? LucideIcons.check : LucideIcons.listPlus,
                      color: alreadyIn ? SoraColors.accentPrimary : SoraColors.textPrimary,
                      size: 19,
                    ),
                    title: Text(
                      alreadyIn ? 'Added to ${pl.name}' : 'Add to ${pl.name}',
                      style: const TextStyle(color: SoraColors.textPrimary, fontSize: 15),
                    ),
                    onTap: () {
                      ref.read(playlistsProvider.notifier).addSongToPlaylist(pl.id, song.id);
                      Navigator.pop(ctx);
                    },
                  );
                }),
                if (onRemoveFromPlaylist != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.trash2, color: SoraColors.accentPrimary, size: 19),
                    title: const Text(
                      'Remove from Playlist',
                      style: TextStyle(color: SoraColors.accentPrimary, fontSize: 15),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onRemoveFromPlaylist!();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
