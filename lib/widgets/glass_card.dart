import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';

/// Refined obsidian glass card: subtle translucent fill + single crisp 0.8px hairline border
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
    this.padding = const EdgeInsets.all(FlowlinePalette.cardPad),
    this.margin,
    this.borderRadius = FlowlinePalette.cardRadius,
    this.glowColor,
    this.strong = false,
    this.blurSigma = 14,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = glowColor != null
        ? glowColor!.withValues(alpha: 0.24)
        : FlowlinePalette.borderHairline;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: glowColor != null
            ? [
                BoxShadow(
                  color: glowColor!.withValues(alpha: 0.08),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            padding: padding,
            decoration: BoxDecoration(
              color: strong
                  ? FlowlinePalette.glassFillStrong
                  : FlowlinePalette.glassFill,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: borderColor, width: 0.8),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Colors.white.withValues(alpha: strong ? 0.065 : 0.045),
                  Colors.white.withValues(alpha: 0.012),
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

/// Consistent drag-handle + optional title row for every bottom sheet
class FlowlineSheetHandle extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? trailing;

  const FlowlineSheetHandle({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: FlowlinePalette.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FlowlinePalette.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
      ],
    );
  }
}

/// Tasteful empty state with soft circular icon halo, 1-line title, 1-line helper & optional CTA
class FlowlineEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? accent;

  const FlowlineEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final c = accent ?? FlowlinePalette.indigo;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.withValues(alpha: 0.08),
              border: Border.all(color: c.withValues(alpha: 0.16), width: 0.8),
            ),
            child: Icon(icon, size: 26, color: FlowlinePalette.textSecondary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: FlowlinePalette.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: FlowlinePalette.textMuted,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: c.withValues(alpha: 0.9),
                foregroundColor: Colors.white,
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Subtle, restrained pill badge (used sparingly: max 1–2 per card)
class FlowlinePill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const FlowlinePill({
    super.key,
    required this.label,
    this.color = FlowlinePalette.indigo,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
