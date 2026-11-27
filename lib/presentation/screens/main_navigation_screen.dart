import 'package:flutter/material.dart';
import '../../core/theme/sora_colors.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/mini_player_widget.dart';
import 'folders_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'search_screen.dart';

/// Main responsive shell with Bottom Overlay Dock matching pen.dev
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    LibraryScreen(),
    FoldersScreen(),
    PlaylistsScreen(),
    SearchScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),

          // Responsive Bottom Overlay Dock (gradient fade + Floating Mini-Player + Bottom Nav Bar)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                24,
                16,
                16 + bottomInset,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x000D0D0F),
                    Color(0xE60D0D0F),
                    Color(0xFF0D0D0F),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
    );
  }
}
