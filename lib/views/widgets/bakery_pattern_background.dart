import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme.dart';

/// Latar belakang tekstur kue minimalis beropasitas rendah di atas kanvas krem
/// agar tampilan hangat tanpa mengganggu keterbacaan kartu konten.
class BakeryPatternBackground extends StatelessWidget {
  final Widget child;

  const BakeryPatternBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        const IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _BakeryPatternPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _BakeryPatternPainter extends CustomPainter {
  const _BakeryPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pinkStroke = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.065)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final sageStroke = Paint()
      ..color = AppColors.sageLeaf.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final sprinkleFill = Paint()
      ..color = AppColors.blushPetal.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    const spacing = 84.0;
    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final offsetX = (r.isOdd ? spacing * 0.5 : 0.0);
        final cx = c * spacing + offsetX + 20;
        final cy = r * spacing + 24;
        final kind = (r + c) % 4;

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(((r * 3 + c) % 5 - 2) * 0.14);

        switch (kind) {
          case 0:
            // Cupcake minimalis
            final base = Path()
              ..moveTo(-7, 2)
              ..lineTo(7, 2)
              ..lineTo(5, 10)
              ..lineTo(-5, 10)
              ..close();
            canvas.drawPath(base, pinkStroke);
            canvas.drawArc(
              const Rect.fromLTWH(-8, -6, 16, 12),
              math.pi,
              math.pi,
              false,
              pinkStroke,
            );
            canvas.drawCircle(const Offset(0, -8), 1.8, pinkStroke);
          case 1:
            // Donut kecil
            canvas.drawCircle(Offset.zero, 8, sageStroke);
            canvas.drawCircle(Offset.zero, 3, sageStroke);
          case 2:
            // Cookie dengan chocochips
            canvas.drawCircle(Offset.zero, 7.5, pinkStroke);
            canvas.drawCircle(const Offset(-2.5, -2), 1.1, sprinkleFill);
            canvas.drawCircle(const Offset(2.5, 1.5), 1.1, sprinkleFill);
            canvas.drawCircle(const Offset(-1, 3), 1.0, sprinkleFill);
          default:
            // Daun / sprinkle halus
            canvas.drawOval(const Rect.fromLTWH(-4, -2, 8, 4), sprinkleFill);
            canvas.drawCircle(const Offset(10, 6), 1.8, sageStroke);
        }

        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
