import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// O grão de café do ícone do app (#170): o Material não tem um. Segue o
/// `IconTheme` (cor e tamanho), como um `Icon`. Em contorno, ou [filled]
/// (a aba escolhida, como a engrenagem cheia de Ajustes), com o sulco
/// vazado: o fundo aparece por ele.
class BeanIcon extends StatelessWidget {
  const BeanIcon({
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.filled = false,
  });

  final double? size;
  final Color? color;
  final String? semanticLabel;
  final bool filled;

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
          painter: BeanPainter(
            color ?? theme.color ?? Colors.black,
            filled: filled,
          ),
        ),
      ),
    );
  }
}

/// O desenho do ícone A (viewBox 48×48): a elipse girada 32° e o sulco.
/// Em contorno, a elipse um pouco menor, para o traço caber no mesmo
/// tamanho; cheio, o sulco recortado da elipse.
class BeanPainter extends CustomPainter {
  const BeanPainter(this.color, {this.filled = false});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 48;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (filled ? 3 : 3.4) * unit
      ..strokeCap = StrokeCap.round;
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
    void oval(double rx, double ry, Paint paint) => canvas
      ..save()
      ..translate(24 * unit, 24 * unit)
      ..rotate(32 * math.pi / 180)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 2 * rx * unit,
          height: 2 * ry * unit,
        ),
        paint,
      )
      ..restore();
    if (!filled) {
      oval(11, 16, line);
      canvas.drawPath(groove, line);
      return;
    }
    // Numa camada própria, para o sulco apagar só o grão.
    canvas.saveLayer(Offset.zero & size, Paint());
    oval(12, 17, Paint()..color = color);
    canvas
      ..drawPath(groove, line..blendMode = BlendMode.clear)
      ..restore();
  }

  @override
  bool shouldRepaint(BeanPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}
