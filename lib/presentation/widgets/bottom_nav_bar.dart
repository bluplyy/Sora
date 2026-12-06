import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import 'liquid_glass_surface.dart';

/// Bottom Navigation Bar (G9LpAW) in True Liquid Glass:
/// - Real-time optical edge refraction via `LiquidGlassSurface` (no blur)
/// - Specular glass rim + elastic stretching glass lens pill across tabs
class SoraBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SoraBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<SoraBottomNavBar> createState() => _SoraBottomNavBarState();
}

class _SoraBottomNavBarState extends State<SoraBottomNavBar>
    with SingleTickerProviderStateMixin {
  static const _items = [
    _NavItem(LucideIcons.disc3, 'Library'),
    _NavItem(LucideIcons.folder, 'Folders'),
    _NavItem(LucideIcons.listMusic, 'Playlists'),
    _NavItem(LucideIcons.search, 'Search'),
  ];

  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex.toDouble();
    _toIndex = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant SoraBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _fromIndex = _currentAnimatedIndex;
      _toIndex = widget.currentIndex.toDouble();
      _controller.forward(from: 0.0);
    }
  }

  double get _currentAnimatedIndex {
    final curved = Curves.easeOutBack.transform(_controller.value);
    return _fromIndex + (_toIndex - _fromIndex) * curved;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      borderRadius: 31,
      refraction: 16.0,
      tint: const Color(0x42121216),
      boxShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          offset: Offset(0, 12),
          blurRadius: 28,
        ),
      ],
      child: SizedBox(
        height: 62,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / _items.length;
              return Stack(
                children: [
                  // Elastic Liquid Glass active pill lens
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (_, _) {
                      final animIdx = _controller.isAnimating
                          ? _currentAnimatedIndex
                          : widget.currentIndex.toDouble();
                      final stretch = _controller.isAnimating
                          ? 1.0 + 0.28 * math.sin(_controller.value * math.pi)
                          : 1.0;
                      final pillWidth = tabWidth * stretch;
                      final maxLeft =
                          (constraints.maxWidth - pillWidth).clamp(0.0, double.infinity);
                      final centerX = (animIdx + 0.5) * tabWidth;
                      final left =
                          (centerX - pillWidth / 2).clamp(0.0, maxLeft);

                      return Positioned(
                        left: left,
                        top: 0,
                        bottom: 0,
                        width: pillWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0x3D2E9BFF),
                                Color(0x210A84FF),
                                Color(0x180A84FF),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0x427AC1FF),
                              width: 0.9,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Foreground Tab Items
                  Row(
                    children: List.generate(_items.length, (i) {
                      final item = _items[i];
                      final isSelected = widget.currentIndex == i;
                      final targetColor = isSelected
                          ? SoraColors.navActive
                          : SoraColors.textPrimary;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onTap(i),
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
              );
            },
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
