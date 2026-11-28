import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/sora_colors.dart';

/// Bottom Navigation Bar (G9LpAW) from pen.dev
/// Floating glass capsule: height 62, cornerRadius 31, padding [6, 8], blur 24
/// Includes smooth sliding blue pill indicator (#0A84FF1F) across tabs.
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
    final alignX = -1.0 + (2.0 * currentIndex / (_items.length - 1));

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
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: SoraColors.glassDark,
              borderRadius: BorderRadius.circular(31),
              border: Border.all(color: SoraColors.glassBorder, width: 1),
            ),
            child: Stack(
              children: [
                // Sliding blue active pill indicator
                AnimatedAlign(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment(alignX, 0.0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / _items.length,
                    heightFactor: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: SoraColors.navActivePill,
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),

                // Foreground Tab Items
                Row(
                  children: List.generate(_items.length, (i) {
                    final item = _items[i];
                    final isSelected = currentIndex == i;
                    final targetColor = isSelected
                        ? SoraColors.navActive
                        : SoraColors.textPrimary;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TweenAnimationBuilder<Color?>(
                              duration: const Duration(milliseconds: 220),
                              tween: ColorTween(
                                begin: targetColor,
                                end: targetColor,
                              ),
                              builder: (_, color, _) => Icon(
                                item.icon,
                                size: 20,
                                color: color ?? targetColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: targetColor,
                              ),
                              child: Text(item.label),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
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
