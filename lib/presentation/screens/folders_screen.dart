import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/track_list_tile.dart';

/// 03 — Local Folders from pen.dev (SbCYE)
class FoldersScreen extends ConsumerStatefulWidget {
  final bool isActive;

  const FoldersScreen({super.key, this.isActive = true});

  @override
  ConsumerState<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends ConsumerState<FoldersScreen> {
  String? _selectedFolder;

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);

    return PopScope(
      canPop: !widget.isActive || _selectedFolder == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedFolder != null) {
          setState(() => _selectedFolder = null);
        }
      },
      child: Scaffold(
        backgroundColor: SoraColors.bgPrimary,
        body: SafeArea(
          bottom: false,
          child: libraryAsync.when(
            data: (songs) => _buildContent(context, songs),
            loading: () => const Center(
              child: CircularProgressIndicator(color: SoraColors.accentPrimary),
            ),
            error: (e, _) => Center(child: Text('$e', style: SoraTheme.artist)),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<SoraSong> songs) {
    // Group songs by local folder name
    final Map<String, List<SoraSong>> folderGroups = {};
    for (final s in songs) {
      folderGroups.putIfAbsent(s.folderName, () => []).add(s);
    }

    final folderNames = folderGroups.keys.toList();
    final visibleSongs = _selectedFolder != null
        ? (folderGroups[_selectedFolder] ?? const <SoraSong>[])
        : songs;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row: "Folders" or "<Folder Name>"
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _selectedFolder != null
                        ? Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  setState(() => _selectedFolder = null),
                              child: Row(
                                children: [
                                  const Icon(
                                    LucideIcons.chevronLeft,
                                    size: 22,
                                    color: SoraColors.accentPrimary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      _selectedFolder!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SoraTheme.screenTitle.copyWith(
                                        fontSize: 24,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : const Text('Folders', style: SoraTheme.screenTitle),
                  ],
                ),

                const SizedBox(height: 16),

                // Directories List Card (only on root view)
                if (_selectedFolder == null && folderNames.isNotEmpty) ...[
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: SoraColors.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SoraColors.divider, width: 1),
                    ),
                    child: Column(
                      children: List.generate(folderNames.length, (i) {
                        final name = folderNames[i];
                        final count = folderGroups[name]!.length;
                        final isLast = i == folderNames.length - 1;

                        return InkWell(
                          onTap: () => setState(() => _selectedFolder = name),
                          child: Container(
                            height: 62,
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
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: SoraColors.bgPrimary,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: SoraColors.divider,
                                      width: 1,
                                    ),
                                  ),
                                  child: const Icon(
                                    LucideIcons.folder,
                                    size: 19,
                                    color: SoraColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: SoraColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '$count tracks',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: SoraColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  LucideIcons.chevronRight,
                                  size: 16,
                                  color: SoraColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Section Label: AUDIO FILES
                const Text('AUDIO FILES', style: SoraTheme.sectionLabel),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),

        if (visibleSongs.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 32, 20, 160),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: Text(
                  'No local audio files found in this folder.',
                  textAlign: TextAlign.center,
                  style: SoraTheme.artist,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
            sliver: SliverFixedExtentList.builder(
              itemExtent: 64,
              itemCount: visibleSongs.length,
              itemBuilder: (_, i) {
                final song = visibleSongs[i];
                return RepaintBoundary(
                  child: TrackListTile(
                    song: song,
                    showDivider: i < visibleSongs.length - 1,
                    onTap: () {
                      ref
                          .read(audioPlayerProvider.notifier)
                          .setQueueAndPlay(visibleSongs, initialIndex: i);
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
