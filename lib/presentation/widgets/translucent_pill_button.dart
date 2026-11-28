import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';

/// Button / Translucent Pill (zct4e) from pen.dev
/// height: 46, gap: 8, padding: [0, 20], cornerRadius: 14
/// In Playlist Detail: fill: $surface-card, stroke: $divider, icon+label $accent-primary
class TranslucentPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const TranslucentPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SoraColors.surfaceCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SoraColors.divider, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: SoraColors.accentPrimary),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: SoraColors.accentPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
