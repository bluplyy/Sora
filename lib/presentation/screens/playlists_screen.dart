import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/artwork_box.dart';
import '../widgets/track_list_tile.dart';
import '../widgets/translucent_pill_button.dart';

/// 04 — Playlist Detail (RNShf) & Offline Playlists Manager
class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  String? _selectedPlaylistId; // null shows first playlist detail matching RNShf, or list when toggled
  bool _showList = false;

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(librarySongsProvider);
    final playlists = ref.watch(playlistsProvider);

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        bottom: false,
        child: libraryAsync.when(
          data: (allSongs) {
            if (_showList || playlists.isEmpty) {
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
    );
  }

  Widget _buildPlaylistsOverview(
    BuildContext context,
    List<SoraPlaylist> playlists,
    List<SoraSong> allSongs,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 160),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                child: const Icon(LucideIcons.plus, size: 17, color: SoraColors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...playlists.map((pl) {
          final plSongs = _resolveSongs(pl, allSongs);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: SoraColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SoraColors.divider, width: 1),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: ArtworkBox(
                song: plSongs.isNotEmpty ? plSongs.first : null,
                width: 48,
                height: 48,
                borderRadius: 8,
              ),
              title: Text(
                pl.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: SoraColors.textPrimary,
                ),
              ),
              subtitle: Text(
                '${plSongs.length} songs',
                style: SoraTheme.artist,
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 18, color: SoraColors.textMuted),
              onTap: () {
                setState(() {
                  _selectedPlaylistId = pl.id;
                  _showList = false;
                });
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlaylistDetail(
    BuildContext context,
    SoraPlaylist playlist,
    List<SoraSong> allSongs,
  ) {
    final playlistSongs = playlist.songIds.isEmpty && playlist.id == 'favorites'
        ? allSongs
        : _resolveSongs(playlist, allSongs);

    final totalMs = playlistSongs.fold<int>(0, (sum, s) => sum + s.durationMs);
    final totalMins = (totalMs / 60000).round();
    final hours = totalMins ~/ 60;
    final mins = totalMins % 60;
    final durationLabel = hours > 0 ? '$hours hr $mins mins' : '$mins mins';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 160),
      children: [
        // Top Nav Bar: "< Playlists"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _showList = true),
              child: const Row(
                children: [
                  Icon(LucideIcons.chevronLeft, size: 20, color: SoraColors.accentPrimary),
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
            GestureDetector(
              onTap: () => _showCreatePlaylistDialog(context),
              child: const Icon(LucideIcons.plus, size: 20, color: SoraColors.accentPrimary),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Playlist Collage Artwork (2x2 responsive grid, cornerRadius 16, shadow)
        Center(
          child: Builder(
            builder: (context) {
              final collageSize = (MediaQuery.of(context).size.width * 0.51).clamp(170.0, 230.0);
              return Container(
                width: collageSize,
                height: collageSize,
                decoration: BoxDecoration(
                  color: SoraColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SoraColors.glassBorder, width: 1),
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
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: _collageTile(playlistSongs, 0)),
                            Expanded(child: _collageTile(playlistSongs, 1)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: _collageTile(playlistSongs, 2)),
                            Expanded(child: _collageTile(playlistSongs, 3)),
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
                    ref.read(audioPlayerProvider.notifier).setQueueAndPlay(playlistSongs, initialIndex: 0);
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
                    if (!ref.read(audioPlayerProvider).isShuffle) {
                      ref.read(audioPlayerProvider.notifier).toggleShuffle();
                    }
                    ref.read(audioPlayerProvider.notifier).setQueueAndPlay(playlistSongs, initialIndex: 0);
                  }
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        if (playlistSongs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No songs in this playlist yet.\nTap "..." on any track to add it here.',
                textAlign: TextAlign.center,
                style: SoraTheme.artist,
              ),
            ),
          )
        else
          ...List.generate(playlistSongs.length, (i) {
            final song = playlistSongs[i];
            return TrackListTile(
              song: song,
              index: i + 1,
              showDivider: i < playlistSongs.length - 1,
              onRemoveFromPlaylist: playlist.songIds.contains(song.id)
                  ? () => ref
                      .read(playlistsProvider.notifier)
                      .removeSongFromPlaylist(playlist.id, song.id)
                  : null,
              onTap: () {
                ref.read(audioPlayerProvider.notifier).setQueueAndPlay(playlistSongs, initialIndex: i);
              },
            );
          }),
      ],
    );
  }

  Widget _collageTile(List<SoraSong> songs, int index) {
    final song = songs.isEmpty ? null : songs[index % songs.length];
    return ArtworkBox(
      song: song,
      width: double.infinity,
      height: double.infinity,
      borderRadius: 0,
      showBorder: false,
      iconSize: 22,
    );
  }

  List<SoraSong> _resolveSongs(SoraPlaylist playlist, List<SoraSong> allSongs) {
    final map = {for (final s in allSongs) s.id: s};
    return playlist.songIds.map((id) => map[id]).whereType<SoraSong>().toList();
  }

  void _showCreatePlaylistDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoraColors.surfaceCard,
        title: const Text('New Playlist', style: TextStyle(color: SoraColors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: SoraColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Playlist name',
            hintStyle: TextStyle(color: SoraColors.textMuted),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: SoraColors.divider)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: SoraColors.accentPrimary)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: SoraColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              ref.read(playlistsProvider.notifier).createPlaylist(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Create', style: TextStyle(color: SoraColors.accentPrimary)),
          ),
        ],
      ),
    );
  }
}
