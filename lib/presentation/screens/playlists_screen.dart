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

/// 04 — Playlists (zROkH) & 05 — Playlist Detail (RNShf) from pen.dev
class PlaylistsScreen extends ConsumerStatefulWidget {
  final bool isActive;

  const PlaylistsScreen({super.key, this.isActive = true});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  String? _selectedPlaylistId; // null => 04 — Playlists, non-null => 05 — Playlist Detail

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);
    final playlists = ref.watch(playlistsProvider);

    return PopScope(
      canPop: !widget.isActive || _selectedPlaylistId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedPlaylistId != null) {
          setState(() => _selectedPlaylistId = null);
        }
      },
      child: Scaffold(
        backgroundColor: SoraColors.bgPrimary,
        body: SafeArea(
          bottom: false,
          child: libraryAsync.when(
            data: (allSongs) {
              if (_selectedPlaylistId == null) {
                return _buildPlaylistsOverview(context, playlists, allSongs);
              }
              final activePlaylist = playlists.firstWhere(
                (p) => p.id == _selectedPlaylistId,
                orElse: () => playlists.first,
              );
              return _buildPlaylistDetail(context, activePlaylist, allSongs);
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: SoraColors.accentPrimary),
            ),
            error: (e, _) => Center(child: Text('$e', style: SoraTheme.artist)),
          ),
        ),
      ),
    );
  }

  /// 04 — Playlists (zROkH)
  Widget _buildPlaylistsOverview(
    BuildContext context,
    List<SoraPlaylist> playlists,
    List<SoraSong> allSongs,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 160),
      children: [
        // Header: "Playlists" + 34x34 circular "+" button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('Playlists', style: SoraTheme.screenTitle),
            GestureDetector(
              onTap: () => _showCreatePlaylistDialog(context),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: SoraColors.divider, width: 1),
                ),
                child: const Icon(
                  LucideIcons.plus,
                  size: 17,
                  color: SoraColors.textPrimary,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Grouped Playlists List Card (cornerRadius: 14, fill: $surface-card, stroke: $divider)
        if (playlists.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: SoraColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SoraColors.divider, width: 1),
            ),
            child: const Center(
              child: Text(
                'No playlists yet. Tap + to create one.',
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
              children: List.generate(playlists.length, (i) {
                final pl = playlists[i];
                final plSongs = _effectiveSongs(pl, allSongs);
                final isLast = i == playlists.length - 1;
                final durationText = _formatTotalDuration(plSongs);

                return InkWell(
                  onTap: () {
                    setState(() => _selectedPlaylistId = pl.id);
                  },
                  child: Container(
                    height: 72,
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
                        // 48x48 Thumbnail (2x2 Collage if >= 2 tracks, else single ArtworkBox)
                        _buildPlaylistThumb(plSongs),
                        const SizedBox(width: 12),

                        // Playlist Info (title 15px w600, meta 12px $text-secondary)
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
                              const SizedBox(height: 3),
                              Text(
                                plSongs.isEmpty
                                    ? '0 songs'
                                    : '${plSongs.length} songs • $durationText',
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

                        const SizedBox(width: 8),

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
      ],
    );
  }

  Widget _buildPlaylistThumb(List<SoraSong> plSongs) {
    if (plSongs.length < 2) {
      return ArtworkBox(
        song: plSongs.isNotEmpty ? plSongs.first : null,
        width: 48,
        height: 48,
        borderRadius: 10,
        iconSize: 20,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _collageTile(plSongs, 0, iconSize: 11)),
                Expanded(child: _collageTile(plSongs, 1, iconSize: 11)),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(child: _collageTile(plSongs, 2, iconSize: 11)),
                Expanded(child: _collageTile(plSongs, 3, iconSize: 11)),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  /// 05 — Playlist Detail (RNShf)
  Widget _buildPlaylistDetail(
    BuildContext context,
    SoraPlaylist playlist,
    List<SoraSong> allSongs,
  ) {
    final playlistSongs = _effectiveSongs(playlist, allSongs);
    final durationLabel = _formatTotalDuration(playlistSongs);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Nav Bar: "< Playlists"
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedPlaylistId = null),
                      child: const Row(
                        children: [
                          Icon(
                            LucideIcons.chevronLeft,
                            size: 20,
                            color: SoraColors.accentPrimary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Playlists',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: SoraColors.accentPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (playlist.id != 'favorites')
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _confirmDeletePlaylist(context, playlist),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: SoraColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Playlist Collage Artwork (2x2 responsive grid, cornerRadius 16, shadow)
                Center(
                  child: Builder(
                    builder: (context) {
                      final collageSize =
                          (MediaQuery.of(context).size.width * 0.51).clamp(
                            170.0,
                            230.0,
                          );
                      return Container(
                        width: collageSize,
                        height: collageSize,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x80000000),
                              offset: Offset(0, 14),
                              blurRadius: 32,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _collageTile(playlistSongs, 0),
                                    ),
                                    Expanded(
                                      child: _collageTile(playlistSongs, 1),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _collageTile(playlistSongs, 2),
                                    ),
                                    Expanded(
                                      child: _collageTile(playlistSongs, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Playlist Title & Meta
                Center(
                  child: Text(
                    playlist.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: SoraColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    '${playlistSongs.length} songs • $durationLabel',
                    style: SoraTheme.artist,
                  ),
                ),

                const SizedBox(height: 16),

                // Action Row: Play & Shuffle side-by-side
                Row(
                  children: [
                    Expanded(
                      child: TranslucentPillButton(
                        icon: LucideIcons.play,
                        label: 'Play',
                        onTap: () {
                          if (playlistSongs.isNotEmpty) {
                            ref
                                .read(audioPlayerProvider.notifier)
                                .setQueueAndPlay(
                                  playlistSongs,
                                  initialIndex: 0,
                                );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TranslucentPillButton(
                        icon: LucideIcons.shuffle,
                        label: 'Shuffle',
                        onTap: () {
                          if (playlistSongs.isNotEmpty) {
                            ref
                                .read(audioPlayerProvider.notifier)
                                .shuffleAndPlay(playlistSongs);
                          }
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),

        if (playlistSongs.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 28, 20, 160),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: Text(
                  'No songs in this playlist yet.\nTap "..." on any track to add it here.',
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
              itemExtent: 60,
              itemCount: playlistSongs.length,
              itemBuilder: (_, i) {
                final song = playlistSongs[i];
                return RepaintBoundary(
                  child: TrackListTile(
                    song: song,
                    index: i + 1,
                    showDivider: i < playlistSongs.length - 1,
                    onRemoveFromPlaylist: playlist.songIds.contains(song.id)
                        ? () => ref
                              .read(playlistsProvider.notifier)
                              .removeSongFromPlaylist(playlist.id, song.id)
                        : null,
                    onTap: () {
                      ref
                          .read(audioPlayerProvider.notifier)
                          .setQueueAndPlay(playlistSongs, initialIndex: i);
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _collageTile(List<SoraSong> songs, int index, {double iconSize = 22}) {
    final song = songs.isEmpty ? null : songs[index % songs.length];
    return ArtworkBox(
      song: song,
      width: double.infinity,
      height: double.infinity,
      borderRadius: 0,
      showBorder: false,
      iconSize: iconSize,
    );
  }

  List<SoraSong> _effectiveSongs(
    SoraPlaylist playlist,
    List<SoraSong> allSongs,
  ) {
    if (playlist.songIds.isEmpty && playlist.id == 'favorites') {
      return allSongs;
    }
    final map = {for (final s in allSongs) s.id: s};
    return playlist.songIds.map((id) => map[id]).whereType<SoraSong>().toList();
  }

  String _formatTotalDuration(List<SoraSong> songs) {
    final totalMs = songs.fold<int>(0, (sum, s) => sum + s.durationMs);
    final totalMins = (totalMs / 60000).round();
    final hours = totalMins ~/ 60;
    final mins = totalMins % 60;
    return hours > 0 ? '$hours hr $mins mins' : '$mins mins';
  }

  void _confirmDeletePlaylist(BuildContext context, SoraPlaylist playlist) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoraColors.surfaceCard,
        title: const Text(
          'Delete Playlist',
          style: TextStyle(color: SoraColors.textPrimary),
        ),
        content: Text(
          'Are you sure you want to delete "${playlist.name}"?',
          style: const TextStyle(color: SoraColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: SoraColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(playlistsProvider.notifier).deletePlaylist(playlist.id);
              setState(() => _selectedPlaylistId = null);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: SoraColors.accentPrimary),
            ),
          ),
        ],
      ),
    );
  }

  void _showCreatePlaylistDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoraColors.surfaceCard,
        title: const Text(
          'New Playlist',
          style: TextStyle(color: SoraColors.textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: SoraColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Playlist name',
            hintStyle: TextStyle(color: SoraColors.textMuted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: SoraColors.divider),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: SoraColors.accentPrimary),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: SoraColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(playlistsProvider.notifier)
                  .createPlaylist(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text(
              'Create',
              style: TextStyle(color: SoraColors.accentPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
