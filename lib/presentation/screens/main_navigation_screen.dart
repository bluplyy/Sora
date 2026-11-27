import 'package:flutter/material.dart';
import '../../core/theme/sora_colors.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/mini_player_widget.dart';
import 'folders_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'search_screen.dart';

/// Main Shell with Bottom Overlay Dock matching pen.dev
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideDesktop = screenWidth > 520;

    final appShell = Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),

          // Bottom Overlay Dock (gradient fade + Floating Mini-Player + Bottom Nav Bar)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  24,
                  16,
                  16 + MediaQuery.of(context).padding.bottom,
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
          ),
        ],
      ),
    );

    if (!isWideDesktop) return appShell;

    // On wide desktop browsers, present cleanly at mobile proportions (393x852)
    return Container(
      color: const Color(0xFF050506),
      child: Center(
        child: Container(
          width: 393,
          height: 852,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: SoraColors.bgPrimary,
            borderRadius: BorderRadius.circular(44),
            border: Border.all(color: SoraColors.divider, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 40,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: appShell,
        ),
      ),
    );
  }
}
