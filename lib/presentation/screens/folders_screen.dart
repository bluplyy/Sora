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
  const FoldersScreen({super.key});

  @override
  ConsumerState<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends ConsumerState<FoldersScreen> {
  String? _selectedFolder;

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);

    return Scaffold(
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 160),
      children: [
        // Header Row: "Folders" + Scan Folder Btn (34x34 circle)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _selectedFolder != null
                ? GestureDetector(
                    onTap: () => setState(() => _selectedFolder = null),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.chevronLeft,
                          size: 22,
                          color: SoraColors.accentPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _selectedFolder!,
                          style: SoraTheme.screenTitle.copyWith(fontSize: 24),
                        ),
                      ],
                    ),
                  )
                : const Text('Folders', style: SoraTheme.screenTitle),
            GestureDetector(
              onTap: () async {
                await ref.read(librarySongsProvider.notifier).scanLibrary();
                final picked = await ref
                    .read(librarySongsProvider.notifier)
                    .pickLocalFiles();
                if (picked > 0 && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added $picked local audio file(s)'),
                      backgroundColor: SoraColors.surfaceCard,
                    ),
                  );
                }
              },
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: const Icon(
                  LucideIcons.folderSync,
                  size: 17,
                  color: SoraColors.textPrimary,
                ),
              ),
            ),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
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

        if (visibleSongs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'No local audio files scanned.\nTap the sync icon above to scan or add audio.',
                textAlign: TextAlign.center,
                style: SoraTheme.artist,
              ),
            ),
          )
        else
          ...List.generate(visibleSongs.length, (i) {
            final song = visibleSongs[i];
            return TrackListTile(
              song: song,
              showDivider: i < visibleSongs.length - 1,
              onTap: () {
                ref
                    .read(audioPlayerProvider.notifier)
                    .setQueueAndPlay(visibleSongs, initialIndex: i);
              },
            );
          }),
      ],
    );
  }
}
