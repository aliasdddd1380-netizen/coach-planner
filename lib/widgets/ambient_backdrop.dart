import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';

/// پس‌زمینه عمیق ابسیدین با هاله نوری شعاعی متحرک بر اساس حال‌وهوای روز انتخاب‌شده (Flowline Calendar)
class AmbientBackdrop extends StatelessWidget {
  final DayMood mood;
  final Widget child;

  const AmbientBackdrop({
    super.key,
    required this.mood,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final primary = FlowlinePalette.accentForMood(mood);
    final secondary = FlowlinePalette.secondaryGlowForMood(mood);

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: primary),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, animatedPrimary, _) {
        final glow = animatedPrimary ?? primary;
        return Stack(
          children: [
            Positioned.fill(
              child: Container(color: FlowlinePalette.obsidian),
            ),
            // Top-left ambient radial glow
            Positioned(
              top: -120,
              right: -90,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glow.withValues(alpha: 0.28),
                      glow.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            // Secondary subtle glow bottom-left
            Positioned(
              bottom: 60,
              left: -100,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 620),
                curve: Curves.easeOutCubic,
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      secondary.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}
