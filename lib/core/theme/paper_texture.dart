import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A textura de papel do tema da cafeteria (#140): pontinhos bem leves a
/// cada [spacing] pixels, por cima do app inteiro.
///
/// Fica por cima, e não atrás das telas, porque cada tela pinta o próprio
/// fundo (o `Scaffold`): um fundo transparente deixaria a tela de baixo
/// aparecer nas animações de troca de tela. Por cima, os pontos são tão
/// claros que não atrapalham a leitura; parecem o grão do papel. Não pega
/// toques e é desenhada uma vez só (o `RepaintBoundary` a separa do que
/// rola embaixo).
class PaperTexture extends StatelessWidget {
  const PaperTexture({required this.child, super.key});

  final Widget child;

  /// A distância entre os pontos.
  static const spacing = 6.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color =
        (dark
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurfaceVariant)
            .withValues(alpha: dark ? 0.04 : 0.06);
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: PaperDotsPainter(color)),
            ),
          ),
        ),
      ],
    );
  }
}

@visibleForTesting
class PaperDotsPainter extends CustomPainter {
  const PaperDotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (
        var y = PaperTexture.spacing / 2;
        y < size.height;
        y += PaperTexture.spacing
      )
        for (
          var x = PaperTexture.spacing / 2;
          x < size.width;
          x += PaperTexture.spacing
        )
          Offset(x, y),
    ];
    canvas.drawPoints(
      ui.PointMode.points,
      points,
      Paint()
        ..color = color
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(PaperDotsPainter oldDelegate) =>
      oldDelegate.color != color;
}
