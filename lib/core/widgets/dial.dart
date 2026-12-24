import 'dart:math' as math;

import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// O mostrador da receita (#142): um botão redondo como o do moedor, com
/// o número no meio e o risco apontando para o valor. Na v1.0.1 ele não
/// gira mais (era difícil acertar o giro com uma mão só): tocar abre a
/// folha do número, com a régua ([onTap]).
///
/// O valor vem pronto em [value] (o mostrador não sabe de gramas nem de
/// segundos); [turns] diz para onde aponta o risco, em voltas.
class Dial extends StatelessWidget {
  const Dial({
    required this.label,
    required this.value,
    this.turns = 0,
    this.footer,
    this.onTap,
    this.size = 96,
    this.changed = false,
    this.error = false,
    this.showLabel = true,
    super.key,
  });

  /// O nome em cima ("Dose") e no leitor de tela.
  final String label;

  /// O número do meio ("18,0"); vazio, um traço.
  final String value;

  /// Para onde aponta o risco: 0 em cima, 0,25 à direita.
  final double turns;

  /// Embaixo: a unidade, ou o valor de antes ("era 13").
  final String? footer;
  final VoidCallback? onTap;
  final double size;

  /// Mudou em relação à receita de onde veio: o ponto dourado no nome.
  final bool changed;

  /// Com erro: o aro na cor de erro.
  final bool error;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final muted = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final value = this.value.isEmpty ? '—' : this.value;
    return Semantics(
      label: label,
      value: value,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          if (showLabel)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: muted.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                  if (changed) ...[
                    const SizedBox(width: 4),
                    ChangedDot(color: colors.highlight),
                  ],
                ],
              ),
            ),
          GestureDetector(
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: CustomPaint(
                painter: DialPainter(
                  turns: turns,
                  face: scheme.surfaceContainerLow,
                  rim: error ? scheme.error : scheme.outlineVariant,
                  rimWidth: error ? 2.5 : 1.5,
                  ticks: scheme.onSurfaceVariant,
                  pointer: scheme.onSurface,
                ),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(size * .2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: AppFonts.numbers(
                          TextStyle(
                            fontSize: size * .22,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (footer case final footer?)
            Text(
              footer,
              style: muted.copyWith(color: error ? scheme.error : null),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

/// O ponto dourado do que mudou (#142).
class ChangedDot extends StatelessWidget {
  const ChangedDot({required this.color, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: const SizedBox.square(dimension: 7),
  );
}

class DialPainter extends CustomPainter {
  const DialPainter({
    required this.turns,
    required this.face,
    required this.rim,
    required this.rimWidth,
    required this.ticks,
    required this.pointer,
  });

  final double turns;
  final Color face;
  final Color rim;
  final double rimWidth;
  final Color ticks;
  final Color pointer;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final knob = r - 14;
    final tick = Paint()
      ..color = ticks.withValues(alpha: .7)
      ..strokeWidth = 1.2;
    // As 24 marcas em volta, como os cliques de um moedor.
    for (var i = 0; i < 24; i++) {
      final a = i * math.pi / 12;
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(
        c + dir * (r - 1),
        c + dir * (r - (i % 3 == 0 ? 10 : 6)),
        tick,
      );
    }
    canvas
      ..drawCircle(c, knob, Paint()..color = face)
      ..drawCircle(
        c,
        knob,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rimWidth
          ..color = rim,
      );
    // O risco que aponta.
    final angle = turns * 2 * math.pi;
    final dir = Offset(math.sin(angle), -math.cos(angle));
    canvas.drawLine(
      c + dir * (knob - 4),
      c + dir * (knob - 13),
      Paint()
        ..color = pointer
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(DialPainter oldDelegate) =>
      oldDelegate.turns != turns ||
      oldDelegate.face != face ||
      oldDelegate.rim != rim ||
      oldDelegate.rimWidth != rimWidth ||
      oldDelegate.ticks != ticks ||
      oldDelegate.pointer != pointer;
}
