import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/track_list_tile.dart';

/// 05 — Search from pen.dev (MCdMQ)
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);
    final recentIds = ref.watch(recentSearchesProvider);

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header "Search"
              const Text('Search', style: SoraTheme.screenTitle),
              const SizedBox(height: 16),

              // Search Input Bar (height 44, radius 12, $surface-card, stroke $divider)
              Container(
                height: 44,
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
                      size: 17,
                      color: SoraColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(
                          fontSize: 14,
                          color: SoraColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Artists, songs, or albums',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: SoraColors.textMuted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (val) =>
                            setState(() => _query = val.trim().toLowerCase()),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        child: const Icon(
                          LucideIcons.x,
                          size: 16,
                          color: SoraColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _query.isEmpty ? 'Recent Searches' : 'Results',
                    style: SoraTheme.sectionHeader,
                  ),
                  if (_query.isEmpty)
                    GestureDetector(
                      onTap: () =>
                          ref.read(recentSearchesProvider.notifier).clear(),
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: SoraColors.accentPrimary,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 6),

              // List
              Expanded(
                child: libraryAsync.when(
                  data: (songs) {
                    final List<SoraSong> items;
                    if (_query.isEmpty) {
                      final byId = {for (final s in songs) s.id: s};
                      items = recentIds
                          .map((id) => byId[id])
                          .whereType<SoraSong>()
                          .toList();
                    } else {
                      items = songs.where((s) {
                        return s.title.toLowerCase().contains(_query) ||
                            s.artist.toLowerCase().contains(_query) ||
                            s.album.toLowerCase().contains(_query) ||
                            s.fileName.toLowerCase().contains(_query);
                      }).toList();
                    }

                    if (items.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 140),
                          child: Text(
                            _query.isEmpty
                                ? 'No recent searches yet'
                                : 'No local matches for "$_query"',
                            style: SoraTheme.artist,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.only(bottom: 160),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final song = items[index];
                        return TrackListTile(
                          song: song,
                          showDivider: index < items.length - 1,
                          onTap: () {
                            ref
                                .read(recentSearchesProvider.notifier)
                                .addRecent(song.id);
                            ref
                                .read(audioPlayerProvider.notifier)
                                .setQueueAndPlay(items, initialIndex: index);
                          },
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: SoraColors.accentPrimary,
                    ),
                  ),
                  error: (e, _) =>
                      Center(child: Text('$e', style: SoraTheme.artist)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
