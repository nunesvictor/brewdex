import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// O grão de café do ícone do app (#4), como ícone de linha: o Material não
/// tem um. Segue o `IconTheme` (cor e tamanho), como um `Icon`.
class BeanIcon extends StatelessWidget {
  const BeanIcon({super.key, this.size, this.color, this.semanticLabel});

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel == null,
      child: SizedBox.square(
        dimension: side,
        child: CustomPaint(
          painter: BeanPainter(color ?? theme.color ?? Colors.black),
        ),
      ),
    );
  }
}

/// O desenho do mock (viewBox 48×48): a elipse girada 32° e o sulco.
class BeanPainter extends CustomPainter {
  const BeanPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 48;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..save()
      ..translate(24 * unit, 24 * unit)
      ..rotate(32 * math.pi / 180)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 24 * unit,
          height: 34 * unit,
        ),
        paint,
      )
      ..restore();
    final groove = Path()
      ..moveTo(17 * unit, 11 * unit)
      ..cubicTo(
        23 * unit,
        16 * unit,
        19 * unit,
        24 * unit,
        24 * unit,
        28 * unit,
      )
      ..cubicTo(
        29 * unit,
        32 * unit,
        28 * unit,
        35 * unit,
        30 * unit,
        38 * unit,
      );
    canvas.drawPath(groove, paint);
  }

  @override
  bool shouldRepaint(BeanPainter oldDelegate) => oldDelegate.color != color;
}
