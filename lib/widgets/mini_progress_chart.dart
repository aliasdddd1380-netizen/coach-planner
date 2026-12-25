import 'package:flutter/material.dart';

import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

/// #50 Pure-Flutter CustomPainter line chart for individual/PR progress (zero chart dependencies)
class MiniProgressChart extends StatelessWidget {
  final List<({String label, double value})> points;
  final Color color;

  const MiniProgressChart({
    super.key,
    required this.points,
    this.color = FlowlinePalette.cyanIce,
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Container(
        height: 110,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: FlowlinePalette.glassFillSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
        ),
        child: const Text(
          'برای رسم نمودار حداقل ۲ رکورد نیاز است',
          style: TextStyle(fontSize: 12, color: FlowlinePalette.textMuted),
        ),
      );
    }

    return Container(
      height: 140,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: FlowlinePalette.glassFillSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
      ),
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _LineChartPainter(points: points, color: color),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(JalaliHelpers.toFa(points.first.label), style: const TextStyle(fontSize: 10, color: FlowlinePalette.textMuted)),
              Text(
                'آخرین: ${JalaliHelpers.toFa(points.last.value.toStringAsFixed(1))}',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color),
              ),
              Text(JalaliHelpers.toFa(points.last.label), style: const TextStyle(fontSize: 10, color: FlowlinePalette.textMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<({String label, double value})> points;
  final Color color;

  _LineChartPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.value).toList();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);

    final path = Path();
    final fillPath = Path();
    final offsets = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final x = size.width * (i / (points.length - 1));
      final norm = (points[i].value - minV) / span;
      final y = size.height - (norm * (size.height - 12)) - 6;
      final pt = Offset(x, y);
      offsets.add(pt);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.25), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = color;
    for (final pt in offsets) {
      canvas.drawCircle(pt, 3.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}
