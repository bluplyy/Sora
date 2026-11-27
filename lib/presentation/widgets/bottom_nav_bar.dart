import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/sora_colors.dart';

/// Bottom Navigation Bar (G9LpAW) from pen.dev
/// Floating glass capsule: height 62, cornerRadius 31, padding [6, 8], blur 24
/// Active tab: fill #0A84FF1F, radius 25, icon & label #0A84FF
/// Inactive tabs: icon & label $text-primary (#F5F5F7)
class SoraBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SoraBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    _NavItem(LucideIcons.disc3, 'Library'),
    _NavItem(LucideIcons.folder, 'Folders'),
    _NavItem(LucideIcons.listMusic, 'Playlists'),
    _NavItem(LucideIcons.search, 'Search'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(31),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            offset: Offset(0, 12),
            blurRadius: 28,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(31),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: SoraColors.glassSurface,
              borderRadius: BorderRadius.circular(31),
              border: Border.all(color: SoraColors.glassBorder, width: 1),
            ),
            child: Row(
              children: List.generate(_items.length, (i) {
                final item = _items[i];
                final isSelected = currentIndex == i;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? SoraColors.navActivePill
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            size: 20,
                            color: isSelected
                                ? SoraColors.navActive
                                : SoraColors.textPrimary,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? SoraColors.navActive
                                  : SoraColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}
