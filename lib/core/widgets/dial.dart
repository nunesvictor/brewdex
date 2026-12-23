import 'dart:async';
import 'dart:math' as math;

import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Quanto o dedo gira para andar um passo: 15°, como um clique de moedor.
const double dialStepAngle = math.pi / 12;

/// O dial da receita (#142): um botão redondo que gira com o dedo, em
/// círculo, como o do moedor. Cada [dialStepAngle] de giro é um passo
/// ([onStep] com +1 ou −1), com uma vibração leve. Tocar abre o ajuste
/// grande ([onTap]).
///
/// O valor vem pronto em [value] (o dial não sabe de gramas nem de
/// segundos); [turns] diz para onde aponta o risco, em voltas.
///
/// No leitor de tela, é um controle deslizante: aumentar e diminuir andam um
/// passo; tocar abre o ajuste.
class Dial extends StatefulWidget {
  const Dial({
    required this.label,
    required this.value,
    this.turns = 0,
    this.footer,
    this.onStep,
    this.onTap,
    this.size = 96,
    this.changed = false,
    this.error = false,
    this.showLabel = true,
    this.ring,
    this.increasedValue,
    this.decreasedValue,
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
  final ValueChanged<int>? onStep;
  final VoidCallback? onTap;
  final double size;

  /// Mudou em relação à receita de onde veio: o ponto dourado no nome.
  final bool changed;

  /// Com erro: o aro na cor de erro.
  final bool error;
  final bool showLabel;

  /// O anel de números em volta, como o do moedor (o ajuste grande): o do
  /// meio é o valor de agora, em cima, onde fica a marca; os outros, dos
  /// lados. Com ele, o que gira são as ranhuras do botão.
  final List<String>? ring;

  /// O valor depois de um passo para a frente e para trás, para o leitor
  /// de tela; sem eles, ele repete o de agora.
  final String? increasedValue;
  final String? decreasedValue;

  @override
  State<Dial> createState() => _DialState();
}

class _DialState extends State<Dial> {
  double? _lastAngle;
  double _pending = 0;

  double _angleOf(Offset local) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final d = local - center;
    return math.atan2(d.dy, d.dx);
  }

  void _start(DragStartDetails details) {
    _lastAngle = _angleOf(details.localPosition);
    _pending = 0;
  }

  void _update(DragUpdateDetails details) {
    final onStep = widget.onStep;
    final last = _lastAngle;
    if (onStep == null || last == null) return;
    final angle = _angleOf(details.localPosition);
    var delta = angle - last;
    // Passar pelo lado esquerdo (−π a π) não é uma volta inteira.
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;
    _lastAngle = angle;
    _pending += delta;
    while (_pending.abs() >= dialStepAngle) {
      final step = _pending.sign.toInt();
      _pending -= step * dialStepAngle;
      unawaited(HapticFeedback.selectionClick());
      onStep(step);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final muted = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final onStep = widget.onStep;
    final value = widget.value.isEmpty ? '—' : widget.value;
    return Semantics(
      label: widget.label,
      value: value,
      increasedValue: onStep == null ? null : widget.increasedValue ?? value,
      decreasedValue: onStep == null ? null : widget.decreasedValue ?? value,
      slider: onStep != null,
      button: widget.onTap != null,
      onIncrease: onStep == null ? null : () => onStep(1),
      onDecrease: onStep == null ? null : () => onStep(-1),
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          if (widget.showLabel)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label.toUpperCase(),
                    style: muted.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                  if (widget.changed) ...[
                    const SizedBox(width: 4),
                    ChangedDot(color: colors.highlight),
                  ],
                ],
              ),
            ),
          GestureDetector(
            onTap: widget.onTap,
            onPanStart: onStep == null ? null : _start,
            onPanUpdate: onStep == null ? null : _update,
            child: SizedBox.square(
              dimension: widget.size,
              child: CustomPaint(
                painter: DialPainter(
                  turns: widget.turns,
                  ring: widget.ring,
                  face: scheme.surfaceContainerLow,
                  rim: widget.error ? scheme.error : scheme.outlineVariant,
                  rimWidth: widget.error ? 2.5 : 1.5,
                  ticks: scheme.onSurfaceVariant,
                  pointer: scheme.onSurface,
                  marker: colors.highlight,
                  ringStyle: theme.textTheme.bodySmall!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(widget.size * .2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: AppFonts.numbers(
                          TextStyle(
                            fontSize:
                                widget.size * (widget.ring == null ? .22 : .2),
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
          if (widget.footer case final footer?)
            Text(
              footer,
              style: muted.copyWith(color: widget.error ? scheme.error : null),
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
    required this.marker,
    required this.ringStyle,
    this.ring,
  });

  final double turns;
  final Color face;
  final Color rim;
  final double rimWidth;
  final Color ticks;
  final Color pointer;
  final Color marker;
  final TextStyle ringStyle;
  final List<String>? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ring = this.ring;
    // Com o anel de números, o botão fica menor, por dentro dele.
    final knob = ring == null ? r - 14 : r * .66;
    final tick = Paint()
      ..color = ticks.withValues(alpha: .7)
      ..strokeWidth = 1.2;
    if (ring == null) {
      for (var i = 0; i < 24; i++) {
        final a = i * dialStepAngle;
        final dir = Offset(math.sin(a), -math.cos(a));
        canvas.drawLine(
          c + dir * (r - 1),
          c + dir * (r - (i % 3 == 0 ? 10 : 6)),
          tick,
        );
      }
    } else {
      // Os números em volta, de −90° a 90°, o de agora em cima.
      final mid = ring.length ~/ 2;
      for (var i = 0; i < ring.length; i++) {
        final a = (i - mid) * math.pi / 6;
        final dir = Offset(math.sin(a), -math.cos(a));
        final text = TextPainter(
          text: TextSpan(
            text: ring[i],
            style: i == mid
                ? ringStyle.copyWith(
                    color: pointer,
                    fontWeight: FontWeight.w600,
                  )
                : ringStyle,
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(
          canvas,
          c + dir * (r - 12) - Offset(text.width / 2, text.height / 2),
        );
      }
      for (var i = -15; i <= 15; i++) {
        final a = i * math.pi / 30;
        final dir = Offset(math.sin(a), -math.cos(a));
        canvas.drawLine(
          c + dir * (r - 26),
          c + dir * (r - (i % 5 == 0 ? 36 : 31)),
          tick,
        );
      }
      // A marca dourada, em cima.
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - knob - 4)
          ..lineTo(c.dx - 6, c.dy - knob - 14)
          ..lineTo(c.dx + 6, c.dy - knob - 14)
          ..close(),
        Paint()..color = marker,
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
    final angle = turns * 2 * math.pi;
    if (ring == null) {
      // O risco que aponta.
      final dir = Offset(math.sin(angle), -math.cos(angle));
      canvas.drawLine(
        c + dir * (knob - 4),
        c + dir * (knob - 13),
        Paint()
          ..color = pointer
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
    } else {
      // As ranhuras do botão, que giram com ele.
      final grip = Paint()..color = ticks.withValues(alpha: .35);
      for (var i = 0; i < 18; i++) {
        final a = angle + i * 2 * math.pi / 18;
        final dir = Offset(math.sin(a), -math.cos(a));
        canvas.drawCircle(c + dir * (knob - 7), 3.5, grip);
      }
    }
  }

  @override
  bool shouldRepaint(DialPainter oldDelegate) =>
      oldDelegate.turns != turns ||
      oldDelegate.face != face ||
      oldDelegate.rim != rim ||
      oldDelegate.rimWidth != rimWidth ||
      oldDelegate.ticks != ticks ||
      oldDelegate.pointer != pointer ||
      oldDelegate.marker != marker ||
      oldDelegate.ring != ring;
}
