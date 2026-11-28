import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/theme/sora_theme.dart';
import '../../logic/audio_settings_notifier.dart';

/// 13 — Settings matching pen.dev (z1UsO)
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(audioSettingsProvider);
    final settingsNotifier = ref.read(audioSettingsProvider.notifier);
    final activeSeconds = settings.crossfadeEnabled ? settings.crossfadeSeconds : 0;

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            // Top Nav: < Library
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.chevronLeft,
                      size: 20,
                      color: SoraColors.accentPrimary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Library',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: SoraColors.accentPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Text('Settings', style: SoraTheme.screenTitle),
            const SizedBox(height: 16),

            // Crossfade Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SoraColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SoraColors.divider, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Crossfade',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: SoraColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Smooth transition between tracks',
                              style: TextStyle(
                                fontSize: 12,
                                color: SoraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _SoraSwitch(
                        value: settings.crossfadeEnabled,
                        onChanged: (v) async {
                          await settingsNotifier.setCrossfadeEnabled(v);
                          if (v && settings.crossfadeSeconds == 0) {
                            await settingsNotifier.setCrossfadeSeconds(5);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Slider Row matching pen.dev o4DIFR: 0s | track with 14px white thumb | Xs
                  Row(
                    children: [
                      const Text(
                        '0s',
                        style: TextStyle(
                          fontSize: 12,
                          color: SoraColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SoraCrossfadeSlider(
                          seconds: activeSeconds,
                          maxSeconds: 12,
                          onChanged: (s) =>
                              settingsNotifier.setCrossfadeSeconds(s),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${activeSeconds}s',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SoraColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Gapless Playback Card
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: SoraColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SoraColors.divider, width: 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Gapless Playback',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: SoraColors.textPrimary,
                    ),
                  ),
                  _SoraSwitch(
                    value: settings.gaplessPlayback,
                    onChanged: (v) => settingsNotifier.setGaplessPlayback(v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoraCrossfadeSlider extends StatelessWidget {
  final int seconds;
  final int maxSeconds;
  final ValueChanged<int> onChanged;

  const _SoraCrossfadeSlider({
    required this.seconds,
    required this.maxSeconds,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const thumbSize = 14.0;
        final usableWidth = (width - thumbSize).clamp(1.0, double.infinity);
        final ratio = (seconds / maxSeconds).clamp(0.0, 1.0);
        final thumbLeft = ratio * usableWidth;
        final fillWidth = (thumbLeft + thumbSize / 2).clamp(0.0, width);

        void handleDx(double dx) {
          final r = ((dx - thumbSize / 2) / usableWidth).clamp(0.0, 1.0);
          onChanged((r * maxSeconds).round());
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => handleDx(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => handleDx(d.localPosition.dx),
          child: SizedBox(
            height: 24,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: SoraColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Container(
                  height: 4,
                  width: fillWidth,
                  decoration: BoxDecoration(
                    color: SoraColors.accentPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Positioned(
                  left: thumbLeft,
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SoraSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SoraSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? SoraColors.accentPrimary : SoraColors.divider,
          borderRadius: BorderRadius.circular(13),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
