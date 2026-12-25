import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';

/// Ultra-diffused Flowline obsidian ambient backdrop supporting custom glow (#22) and AMOLED (#21)
class AmbientBackdrop extends StatelessWidget {
  final DayMood mood;
  final Color? customGlow;
  final bool amoled;
  final Widget child;

  const AmbientBackdrop({
    super.key,
    required this.mood,
    this.customGlow,
    this.amoled = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final primary = customGlow ?? FlowlinePalette.accentForMood(mood);
    final secondary = FlowlinePalette.secondaryGlowForMood(mood);
    final baseBg = amoled ? FlowlinePalette.amoledBlack : FlowlinePalette.obsidian;
    final topAlpha = amoled ? 0.09 : 0.13;
    final bottomAlpha = amoled ? 0.05 : 0.075;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: primary),
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      builder: (context, animatedPrimary, _) {
        final glow = animatedPrimary ?? primary;
        return Stack(
          children: [
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 360),
                color: baseBg,
              ),
            ),
            // Wide, ultra-diffused top-right ambient glow (never a harsh neon circle)
            Positioned(
              top: -210,
              right: -140,
              child: IgnorePointer(
                child: Container(
                  width: 520,
                  height: 520,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        glow.withValues(alpha: topAlpha),
                        glow.withValues(alpha: topAlpha * 0.35),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.48, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            // Soft bottom-left counter-glow
            Positioned(
              bottom: -140,
              left: -160,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  width: 440,
                  height: 440,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        secondary.withValues(alpha: bottomAlpha),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 1.0],
                    ),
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
