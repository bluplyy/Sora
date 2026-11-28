import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';
import '../widgets/track_list_tile.dart';
import '../widgets/translucent_pill_button.dart';
import 'recently_added_screen.dart';
import 'settings_screen.dart';

/// 01 — Library (Home) from pen.dev (zYFHt) & linked 08 — Recently Added (heMgq)
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  bool _showRecentlyAdded = false;

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);

    return PopScope(
      canPop: !_showRecentlyAdded,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showRecentlyAdded) {
          setState(() => _showRecentlyAdded = false);
        }
      },
      child: _showRecentlyAdded
          ? RecentlyAddedScreen(
              onBack: () => setState(() => _showRecentlyAdded = false),
            )
          : Scaffold(
              backgroundColor: SoraColors.bgPrimary,
              body: SafeArea(
                bottom: false,
                child: libraryAsync.when(
                  data: (songs) => _buildContent(context, ref, songs),
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: SoraColors.accentPrimary,
                    ),
                  ),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Unable to read local audio: $e',
                        textAlign: TextAlign.center,
                        style: SoraTheme.artist,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    List<SoraSong> songs,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardSize = (screenWidth * 0.356).clamp(132.0, 180.0);

    if (songs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text('Library', style: SoraTheme.screenTitle),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(),
                      ),
                    );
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
                      LucideIcons.settings,
                      size: 17,
                      color: SoraColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SoraColors.surfaceCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SoraColors.divider),
              ),
              child: Column(
                children: [
                  const Icon(
                    LucideIcons.disc3,
                    size: 40,
                    color: SoraColors.textSecondary,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No Local Audio Found',
                    style: SoraTheme.sectionHeader,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sora plays audio files directly from your local device storage offline.',
                    textAlign: TextAlign.center,
                    style: SoraTheme.artist,
                  ),
                  const SizedBox(height: 20),
                  TranslucentPillButton(
                    icon: LucideIcons.folderPlus,
                    label: 'Select Local Audio Files',
                    onTap: () => ref
                        .read(librarySongsProvider.notifier)
                        .pickLocalFiles(),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () =>
                        ref.read(librarySongsProvider.notifier).scanLibrary(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Rescan Device Storage',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: SoraColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      );
    }

    final recentSongs = songs.take(6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 160),
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('Library', style: SoraTheme.screenTitle),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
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
                  LucideIcons.settings,
                  size: 17,
                  color: SoraColors.textPrimary,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        // Recently Added Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recently Added', style: SoraTheme.sectionHeader),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _showRecentlyAdded = true),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Text(
                  'See All',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: SoraColors.accentPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Horizontal Album Carousel (responsive square cards, gap 14, radius 12)
        SizedBox(
          height: cardSize + 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recentSongs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, index) {
              final song = recentSongs[index];
              return GestureDetector(
                onTap: () {
                  ref
                      .read(audioPlayerProvider.notifier)
                      .setQueueAndPlay(songs, initialIndex: index);
                },
                child: SizedBox(
                  width: cardSize,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ArtworkBox(
                        song: song,
                        width: cardSize,
                        height: cardSize,
                        borderRadius: 12,
                        iconSize: 36,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        song.album != 'Unknown Album' ? song.album : song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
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
                          fontWeight: FontWeight.w400,
                          color: SoraColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 13),

        // All Tracks Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('All Tracks', style: SoraTheme.sectionHeader),
            GestureDetector(
              onTap: () {
                if (!ref.read(audioPlayerProvider).isShuffle) {
                  ref.read(audioPlayerProvider.notifier).toggleShuffle();
                }
                ref
                    .read(audioPlayerProvider.notifier)
                    .setQueueAndPlay(songs, initialIndex: 0);
              },
              child: const Row(
                children: [
                  Icon(
                    LucideIcons.shuffle,
                    size: 13,
                    color: SoraColors.accentPrimary,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Shuffle',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: SoraColors.accentPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        // All Tracks List
        ...List.generate(songs.length, (i) {
          final song = songs[i];
          return TrackListTile(
            song: song,
            showDivider: i < songs.length - 1,
            onTap: () {
              ref
                  .read(audioPlayerProvider.notifier)
                  .setQueueAndPlay(songs, initialIndex: i);
            },
          );
        }),
      ],
    );
  }
}
