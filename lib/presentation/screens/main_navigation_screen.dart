import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../logic/audio_player_notifier.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/liquid_glass_surface.dart';
import '../widgets/mini_player_widget.dart';
import 'add_to_playlist_screen.dart';
import 'folders_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'search_screen.dart';

/// Main responsive shell with Liquid Glass Bottom Overlay Dock
class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final selectedIds = ref.watch(songSelectionProvider);
    final isSelecting = selectedIds.isNotEmpty;

    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isSelecting) {
          ref.read(songSelectionProvider.notifier).clear();
        }
      },
      child: Scaffold(
        backgroundColor: SoraColors.bgPrimary,
        body: Stack(
          children: [
            RepaintBoundary(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  LibraryScreen(isActive: _currentIndex == 0 && !isSelecting),
                  FoldersScreen(isActive: _currentIndex == 1 && !isSelecting),
                  PlaylistsScreen(isActive: _currentIndex == 2 && !isSelecting),
                  const SearchScreen(),
                ],
              ),
            ),

            // Responsive Bottom Overlay Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 16 + bottomInset),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x000D0D0F),
                      Color(0x2E0D0D0F),
                      Color(0x700D0D0F),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelecting)
                      _SelectionActionBar(
                        selectedCount: selectedIds.length,
                        onCancel: () =>
                            ref.read(songSelectionProvider.notifier).clear(),
                        onAddToPlaylist: () async {
                          final saved = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => AddToPlaylistScreen(
                                songIds: selectedIds.toList(),
                              ),
                            ),
                          );
                          if (saved == true && mounted) {
                            ref.read(songSelectionProvider.notifier).clear();
                          }
                        },
                      )
                    else
                      const MiniPlayerWidget(),
                    const SizedBox(height: 10),
                    SoraBottomNavBar(
                      currentIndex: _currentIndex,
                      onTap: (i) => setState(() => _currentIndex = i),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectionActionBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onCancel;
  final VoidCallback onAddToPlaylist;

  const _SelectionActionBar({
    required this.selectedCount,
    required this.onCancel,
    required this.onAddToPlaylist,
  });

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      borderRadius: 28,
      refraction: 14.0,
      tint: const Color(0x52141418),
      child: SizedBox(
        height: 54,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCancel,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: SoraColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$selectedCount selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SoraColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAddToPlaylist,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: SoraColors.accentPrimary,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.circlePlus,
                        size: 15,
                        color: Colors.white,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Add to Playlist',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
