import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';
import '../widgets/track_options_sheet.dart';

enum _RecentSortMode { recentlyAdded, titleAsc, artistAsc }

/// 08 — Recently Added (See All) matching pen.dev (heMgq)
class RecentlyAddedScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const RecentlyAddedScreen({super.key, this.onBack});

  @override
  ConsumerState<RecentlyAddedScreen> createState() =>
      _RecentlyAddedScreenState();
}

class _RecentlyAddedScreenState extends ConsumerState<RecentlyAddedScreen> {
  _RecentSortMode _sortMode = _RecentSortMode.recentlyAdded;

  List<SoraSong> _sortedSongs(List<SoraSong> songs) {
    final copy = List<SoraSong>.from(songs);
    switch (_sortMode) {
      case _RecentSortMode.recentlyAdded:
        copy.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
      case _RecentSortMode.titleAsc:
        copy.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case _RecentSortMode.artistAsc:
        copy.sort(
          (a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
        );
    }
    return copy;
  }

  String get _sortLabel {
    switch (_sortMode) {
      case _RecentSortMode.recentlyAdded:
        return 'Newest First';
      case _RecentSortMode.titleAsc:
        return 'Title A–Z';
      case _RecentSortMode.artistAsc:
        return 'Artist A–Z';
    }
  }

  void _cycleSort() {
    setState(() {
      final values = _RecentSortMode.values;
      _sortMode = values[(_sortMode.index + 1) % values.length];
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1400),
          content: Text('Sorted by $_sortLabel'),
          backgroundColor: SoraColors.surfaceCard,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final metaHeight = (16.0 + 34.0 * textScale).ceilToDouble();

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        bottom: false,
        child: libraryAsync.when(
          data: (songs) {
            final sorted = _sortedSongs(songs);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Nav Bar: < Library + 32x32 circular Sort button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (widget.onBack != null) {
                                  widget.onBack!();
                                } else {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: const Row(
                                children: [
                                  Icon(
                                    LucideIcons.chevronLeft,
                                    size: 20,
                                    color: SoraColors.accentPrimary,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Library',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: SoraColors.accentPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _cycleSort,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: SoraColors.surfaceCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: SoraColors.divider,
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.arrowUpDown,
                                  size: 15,
                                  color: SoraColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Recently Added',
                          style: SoraTheme.screenTitle,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                if (sorted.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text('No local tracks found', style: SoraTheme.artist),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
                    sliver: SliverLayoutBuilder(
                      builder: (context, sliverConstraints) {
                        final tileWidth =
                            ((sliverConstraints.crossAxisExtent - 14) / 2)
                                .clamp(60.0, double.infinity);
                        return SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 18,
                            mainAxisExtent: tileWidth + metaHeight,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final song = sorted[index];
                              final primaryLabel =
                                  song.album != 'Unknown Album'
                                      ? song.album
                                      : song.title;
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  ref
                                      .read(audioPlayerProvider.notifier)
                                      .setQueueAndPlay(
                                        sorted,
                                        initialIndex: index,
                                      );
                                },
                                onLongPress: () => showTrackOptionsSheet(
                                  context,
                                  ref,
                                  song,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 1,
                                      child: ArtworkBox(
                                        song: song,
                                        width: double.infinity,
                                        height: double.infinity,
                                        borderRadius: 12,
                                        iconSize: 40,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      primaryLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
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
                                        fontWeight: FontWeight.w400,
                                        color: SoraColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            childCount: sorted.length,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: SoraColors.accentPrimary),
          ),
          error: (e, _) => Center(child: Text('$e', style: SoraTheme.artist)),
        ),
      ),
    );
  }
}
