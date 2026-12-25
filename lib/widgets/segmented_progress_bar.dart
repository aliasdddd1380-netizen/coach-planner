import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

/// نوار پیشرفت نقطه‌ای/کپسولی الهام‌گرفته از پنل آماری Flowline Calendar (مثلاً ۷ از ۱۲)
class SegmentedProgressBar extends StatelessWidget {
  final String title;
  final int completed;
  final int total;
  final Color accent;
  final int segments;

  const SegmentedProgressBar({
    super.key,
    required this.title,
    required this.completed,
    required this.total,
    required this.accent,
    this.segments = 12,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    final filledCount = (ratio * segments).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: FlowlinePalette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${JalaliHelpers.toFa(completed)} / ${JalaliHelpers.toFa(total)}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(segments, (i) {
            final isFilled = i < filledCount;
            return Expanded(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 220 + i * 20),
                height: 7,
                margin: EdgeInsets.only(left: i == segments - 1 ? 0 : 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isFilled
                      ? accent
                      : Colors.white.withValues(alpha: 0.09),
                  boxShadow: isFilled
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.45),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
