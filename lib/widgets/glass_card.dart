import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';

/// کارت شیشه‌ای تیره با BackdropFilter و حاشیه نورانی ۱ پیکسلی (Flowline Glassmorphism)
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? glowColor;
  final bool strong;
  final double blurSigma;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.borderRadius = 20,
    this.glowColor,
    this.strong = false,
    this.blurSigma = 18,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = glowColor != null
        ? glowColor!.withValues(alpha: 0.34)
        : FlowlinePalette.borderHairline;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (glowColor ?? Colors.black).withValues(alpha: glowColor != null ? 0.18 : 0.35),
            blurRadius: glowColor != null ? 24 : 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            padding: padding,
            decoration: BoxDecoration(
              color: strong
                  ? FlowlinePalette.surfaceGlassStrong
                  : FlowlinePalette.surfaceGlass,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: borderColor, width: 1.0),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Colors.white.withValues(alpha: 0.06),
                  Colors.white.withValues(alpha: 0.015),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
