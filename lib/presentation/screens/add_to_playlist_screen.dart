import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';

/// 10 — Add to Playlist matching pen.dev (hXKo5)
class AddToPlaylistScreen extends ConsumerStatefulWidget {
  final SoraSong? song;
  final List<int>? songIds;

  const AddToPlaylistScreen({
    super.key,
    this.song,
    this.songIds,
  }) : assert(song != null || songIds != null);

  @override
  ConsumerState<AddToPlaylistScreen> createState() =>
      _AddToPlaylistScreenState();
}

class _AddToPlaylistScreenState extends ConsumerState<AddToPlaylistScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selectedIds;
  String _query = '';

  List<int> get _targetSongIds =>
      widget.songIds ?? [if (widget.song != null) widget.song!.id];

  bool get _isMultiSelect => _targetSongIds.length > 1;

  @override
  void initState() {
    super.initState();
    final playlists = ref.read(playlistsProvider);
    final ids = _targetSongIds;
    if (ids.length == 1) {
      final singleId = ids.first;
      _selectedIds = playlists
          .where((p) => p.songIds.contains(singleId))
          .map((p) => p.id)
          .toSet();
    } else {
      _selectedIds = playlists
          .where((p) => ids.isNotEmpty && ids.every(p.songIds.contains))
          .map((p) => p.id)
          .toSet();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveAndClose() async {
    final ids = _targetSongIds;
    final notifier = ref.read(playlistsProvider.notifier);
    if (_isMultiSelect) {
      await notifier.addSongsToPlaylists(ids, _selectedIds);
    } else if (ids.isNotEmpty) {
      await notifier.setSongPlaylists(ids.first, _selectedIds);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final playlists = ref.watch(playlistsProvider);
    final allSongs =
        ref.watch(librarySongsProvider).asData?.value ?? const <SoraSong>[];
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? playlists
        : playlists.where((p) => p.name.toLowerCase().contains(q)).toList();

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          children: [
            // Top Nav Bar: Cancel | Add to Playlist | Done
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: SoraColors.accentPrimary,
                    ),
                  ),
                ),
                const Text(
                  'Add to Playlist',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: SoraColors.textPrimary,
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _saveAndClose,
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: SoraColors.accentPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Search Bar (height 42, radius 12)
            Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: SoraColors.surfaceCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SoraColors.divider, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.search,
                    size: 16,
                    color: SoraColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(
                        fontSize: 14,
                        color: SoraColors.textPrimary,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Find a playlist',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: SoraColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      child: const Icon(
                        LucideIcons.x,
                        size: 15,
                        color: SoraColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Grouped Playlists List Card
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: const Center(
                  child: Text(
                    'No playlists found',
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
                child: Column(
                  children: List.generate(filtered.length, (i) {
                    final pl = filtered[i];
                    final isSelected = _selectedIds.contains(pl.id);
                    final isLast = i == filtered.length - 1;
                    final songMap = {for (final s in allSongs) s.id: s};
                    final coverSong = pl.songIds
                        .map((id) => songMap[id])
                        .whereType<SoraSong>()
                        .firstOrNull;

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedIds.remove(pl.id);
                          } else {
                            _selectedIds.add(pl.id);
                          }
                        });
                      },
                      child: Container(
                        height: 68,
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
                              song: coverSong,
                              width: 44,
                              height: 44,
                              borderRadius: 10,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pl.name,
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
                                    '${pl.songIds.length} songs',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SoraColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? SoraColors.accentPrimary
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? null
                                    : Border.all(
                                        color: SoraColors.textMuted,
                                        width: 1.5,
                                      ),
                              ),
                              child: isSelected
                                  ? const Icon(
                                      LucideIcons.check,
                                      size: 13,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
