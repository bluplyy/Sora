import 'package:flutter/material.dart';
import '../../core/theme/sora_colors.dart';

/// Badge / Audio Format (yGMzK) from pen.dev
/// padding: [3, 7], cornerRadius: 4, transparent fill, 1px $divider stroke
class AudioFormatBadge extends StatelessWidget {
  final String label;

  const AudioFormatBadge({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: SoraColors.divider,
          width: 1,
        ),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: SoraColors.textSecondary,
          letterSpacing: 0.6,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Badge / Quality Pill (V9Pza) from pen.dev
/// padding: [4, 10], cornerRadius: 999, fill: $surface-card, stroke: $divider
class QualityPillBadge extends StatelessWidget {
  final String label;

  const QualityPillBadge({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: SoraColors.surfaceCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: SoraColors.divider,
          width: 1,
        ),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: SoraColors.textSecondary,
          letterSpacing: 0.5,
          height: 1.0,
        ),
      ),
    );
  }
}
