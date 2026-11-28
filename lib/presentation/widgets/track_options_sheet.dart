import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../screens/add_to_playlist_screen.dart';
import '../screens/file_info_screen.dart';
import 'artwork_box.dart';

/// 09 — Track Options bottom sheet matching pen.dev (UT8z2)
Future<void> showTrackOptionsSheet(
  BuildContext context,
  WidgetRef ref,
  SoraSong song, {
  VoidCallback? onRemoveFromPlaylist,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (sheetCtx) {
      final bottomInset = MediaQuery.of(sheetCtx).padding.bottom;
      return Container(
        decoration: const BoxDecoration(
          color: SoraColors.surfaceCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: SoraColors.glassBorder, width: 1),
          ),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Grabber
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Track Header
            Container(
              padding: const EdgeInsets.only(top: 4, bottom: 14),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: SoraColors.divider, width: 1),
                ),
              ),
              child: Row(
                children: [
                  ArtworkBox(
                    song: song,
                    width: 52,
                    height: 52,
                    borderRadius: 10,
                    iconSize: 22,
                  ),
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
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: SoraColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: SoraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Quick Actions Row (Play Next | Add to Playlist)
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: LucideIcons.listPlus,
                    iconColor: SoraColors.accentPrimary,
                    label: 'Play Next',
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      ref
                          .read(audioPlayerProvider.notifier)
                          .playNextInQueue(song);
                      ref
                          .read(queueNotificationProvider.notifier)
                          .show('Playing ${song.title} Next');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: LucideIcons.circlePlus,
                    iconColor: SoraColors.textPrimary,
                    label: 'Add to Playlist',
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddToPlaylistScreen(song: song),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Menu Actions Card (label on left, trailing 18px icon on right)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF242429),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MenuActionRow(
                    label: 'Add to Queue',
                    icon: LucideIcons.listEnd,
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      ref.read(audioPlayerProvider.notifier).addToQueue(song);
                      ref
                          .read(queueNotificationProvider.notifier)
                          .show('Added ${song.title} to Queue');
                    },
                  ),
                  const Divider(height: 1, color: SoraColors.divider),
                  _MenuActionRow(
                    label: 'View File Info',
                    icon: LucideIcons.info,
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FileInfoScreen(song: song),
                        ),
                      );
                    },
                  ),
                  if (onRemoveFromPlaylist != null) ...[
                    const Divider(height: 1, color: SoraColors.divider),
                    _MenuActionRow(
                      label: 'Remove from Playlist',
                      icon: LucideIcons.trash2,
                      iconColor: SoraColors.accentPrimary,
                      textColor: SoraColors.accentPrimary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        onRemoveFromPlaylist();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF242429),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: SoraColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuActionRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color textColor;
  final String label;
  final VoidCallback onTap;

  const _MenuActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = SoraColors.textSecondary,
    this.textColor = SoraColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
            Icon(icon, size: 18, color: iconColor),
          ],
        ),
      ),
    );
  }
}
