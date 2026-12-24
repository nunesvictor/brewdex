import 'dart:async';

import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Uma faixa recomendada de um número (v1.0.1): o tempo do estilo, a
/// proporção, a temperatura.
typedef TargetBand = ({double min, double max});

/// Que palavras a frase da faixa usa: o tempo é "mais curto" ou "mais
/// longo"; a quantidade, "menos" ou "mais"; a temperatura, "mais fria" ou
/// "mais quente".
enum TargetWords { time, amount, temperature }

/// A frase embaixo do número: se [value] está na [band] e, fora dela, para
/// que lado. [range] é a faixa já escrita ("25–32 s").
({String text, bool onTarget}) targetStatus(
  AppLocalizations l10n,
  double value,
  TargetBand band,
  TargetWords words,
  String range,
) {
  // Uma folga de arredondamento: 0,1 g somado dez vezes não dá 1,0 exato.
  const slack = 1e-6;
  if (value < band.min - slack) {
    return (
      text: switch (words) {
        TargetWords.time => l10n.targetShorter(range),
        TargetWords.amount => l10n.targetLess(range),
        TargetWords.temperature => l10n.targetColder(range),
      },
      onTarget: false,
    );
  }
  if (value > band.max + slack) {
    return (
      text: switch (words) {
        TargetWords.time => l10n.targetLonger(range),
        TargetWords.amount => l10n.targetMore(range),
        TargetWords.temperature => l10n.targetHotter(range),
      },
      onTarget: false,
    );
  }
  return (text: l10n.targetOn(range), onTarget: true);
}

/// Abre a folha do número (v1.0.1). Ela não fecha arrastando para baixo,
/// para o dedo que corre a régua não levar a folha junto: fecha no Pronto
/// ou num toque fora. [builder] recebe uma função que redesenha a folha.
Future<void> showNumberSheet(
  BuildContext context, {
  required Widget Function(BuildContext context, VoidCallback changed) builder,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  enableDrag: false,
  builder: (context) => StatefulBuilder(
    builder: (context, setSheet) => builder(context, () => setSheet(() {})),
  ),
);

/// O corpo da folha do número (v1.0.1): o nome, o número grande entre o −
/// e o +, a frase da faixa, a régua, as dicas, o campo para digitar e o
/// Pronto. Sem [onStep] (um valor que não é número, como a moagem "2.5.3"),
/// a régua e os botões ficam parados e só o campo vale.
class NumberSheet extends StatelessWidget {
  const NumberSheet({
    required this.title,
    required this.value,
    required this.display,
    required this.step,
    required this.format,
    required this.field,
    this.unit = '',
    this.onStep,
    this.band,
    this.status,
    this.header = const [],
    this.hints = const [],
    this.labelEvery = 5,
    super.key,
  });

  final String title;

  /// O valor no meio da régua; sem ele (campo vazio), a régua parte daqui.
  final double value;

  /// O número grande como está no campo; vazio, um traço.
  final String display;
  final String unit;
  final double step;
  final String Function(double value) format;
  final ValueChanged<int>? onStep;

  /// A faixa recomendada, em dourado na régua, e a [status] dela.
  final TargetBand? band;
  final ({String text, bool onTarget})? status;

  /// Logo embaixo do nome: o moedor, os atalhos do peso.
  final List<Widget> header;

  /// Embaixo da régua, em cinza.
  final List<String> hints;
  final int labelEvery;

  /// O campo para digitar, com o teclado do tipo do número.
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final onStep = this.onStep;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Center(child: MenuLabel(title)),
            ...header,
            Row(
              children: [
                StepButton(
                  icon: Icons.remove,
                  tooltip: l10n.stepLess,
                  onStep: onStep == null ? null : () => onStep(-1),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: display.isEmpty ? '—' : display),
                          if (unit.isNotEmpty)
                            TextSpan(
                              text: ' $unit',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      style: AppFonts.numbers(
                        TextStyle(fontSize: 56, color: scheme.onSurface),
                      ),
                    ),
                  ),
                ),
                StepButton(
                  icon: Icons.add,
                  tooltip: l10n.stepMore,
                  onStep: onStep == null ? null : () => onStep(1),
                ),
              ],
            ),
            if (status case final status?)
              Text(
                status.text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: status.onTarget
                      ? colors.highlight
                      : scheme.onSurfaceVariant,
                ),
              ),
            NumberRuler(
              label: title,
              value: value,
              step: step,
              format: format,
              band: band,
              labelEvery: labelEvery,
              onStep: onStep,
            ),
            for (final hint in hints)
              Text(hint, textAlign: TextAlign.center, style: muted),
            field,
            BigButton(
              label: l10n.actionDone,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// O − ou o + da folha do número: um toque é um passo; segurando, repete.
class StepButton extends StatefulWidget {
  const StepButton({
    required this.icon,
    required this.tooltip,
    required this.onStep,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onStep;

  @override
  State<StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<StepButton> {
  Timer? _repeat;

  void _start() {
    _repeat?.cancel();
    _repeat = Timer(const Duration(milliseconds: 400), () {
      _repeat = Timer.periodic(
        const Duration(milliseconds: 80),
        (_) => widget.onStep?.call(),
      );
    });
  }

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onStep = widget.onStep;
    // O dedo parado em cima começa a repetir. Um Listener, e não um gesto:
    // o toque longo do Tooltip ganharia a disputa.
    return Listener(
      onPointerDown: onStep == null ? null : (_) => _start(),
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: IconButton.outlined(
        tooltip: widget.tooltip,
        iconSize: 28,
        constraints: const BoxConstraints.tightFor(width: 58, height: 58),
        onPressed: onStep,
        icon: Icon(widget.icon),
      ),
    );
  }
}

/// Quantos pixels da régua valem um passo.
const double rulerStepWidth = 16;

/// A régua horizontal da folha do número (v1.0.1), no lugar do giro do
/// dial: arrastar para a esquerda aumenta, como uma balança de cozinha que
/// corre sob a marca dourada do meio. Cada passo vibra de leve; soltando
/// com força, ela segue um pouco e para. A faixa recomendada ([band]) fica
/// em dourado claro atrás dos traços.
class NumberRuler extends StatefulWidget {
  const NumberRuler({
    required this.label,
    required this.value,
    required this.step,
    required this.format,
    this.onStep,
    this.band,
    this.labelEvery = 5,
    super.key,
  });

  final String label;
  final double value;
  final double step;
  final String Function(double value) format;
  final ValueChanged<int>? onStep;
  final TargetBand? band;

  /// De quantos em quantos passos um número em cima do traço.
  final int labelEvery;

  @override
  State<NumberRuler> createState() => _NumberRulerState();
}

class _NumberRulerState extends State<NumberRuler>
    with SingleTickerProviderStateMixin {
  /// O que o dedo andou e ainda não virou um passo, em pixels.
  double _drift = 0;
  late final AnimationController _fling = AnimationController.unbounded(
    vsync: this,
  )..addListener(_flung);
  double _flingLast = 0;

  @override
  void dispose() {
    _fling.dispose();
    super.dispose();
  }

  /// Anda [pixels] (positivo aumenta) e dá os passos inteiros. No zero,
  /// para: não há número negativo.
  void _move(double pixels) {
    final onStep = widget.onStep;
    if (onStep == null) return;
    var drift = _drift + pixels;
    var value = widget.value;
    while (drift.abs() >= rulerStepWidth) {
      final step = drift.sign.toInt();
      if (value + step * widget.step < -1e-9) {
        drift = 0;
        _fling.stop();
        break;
      }
      drift -= step * rulerStepWidth;
      value += step * widget.step;
      unawaited(HapticFeedback.selectionClick());
      onStep(step);
    }
    setState(() => _drift = drift);
  }

  void _flung() {
    final now = _fling.value;
    _move(now - _flingLast);
    _flingLast = now;
  }

  void _end(DragEndDetails details) {
    // Arrastar para a esquerda (velocidade negativa) aumenta.
    final velocity = -details.velocity.pixelsPerSecond.dx;
    if (velocity.abs() < 200) {
      setState(() => _drift = 0);
      return;
    }
    _flingLast = 0;
    _fling.value = 0;
    _fling
        .animateWith(FrictionSimulation(0.05, 0, velocity))
        .whenCompleteOrCancel(() {
          if (mounted) setState(() => _drift = 0);
        });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final onStep = widget.onStep;
    final value = widget.format(widget.value);
    return Semantics(
      label: widget.label,
      value: value,
      slider: onStep != null,
      increasedValue: widget.format(widget.value + widget.step),
      decreasedValue: widget.value < widget.step
          ? value
          : widget.format(widget.value - widget.step),
      onIncrease: onStep == null ? null : () => onStep(1),
      onDecrease: onStep == null || widget.value < widget.step
          ? null
          : () => onStep(-1),
      excludeSemantics: true,
      child: GestureDetector(
        onHorizontalDragStart: onStep == null ? null : (_) => _fling.stop(),
        onHorizontalDragUpdate: onStep == null
            ? null
            : (details) => _move(-details.delta.dx),
        onHorizontalDragEnd: onStep == null ? null : _end,
        child: SizedBox(
          height: 70,
          width: double.infinity,
          child: CustomPaint(
            painter: RulerPainter(
              value: widget.value,
              drift: _drift,
              step: widget.step,
              band: widget.band,
              labelEvery: widget.labelEvery,
              format: widget.format,
              ink: scheme.onSurfaceVariant,
              line: scheme.outlineVariant,
              bandColor: colors.highlightContainer,
              marker: colors.highlight,
              textStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RulerPainter extends CustomPainter {
  const RulerPainter({
    required this.value,
    required this.drift,
    required this.step,
    required this.labelEvery,
    required this.format,
    required this.ink,
    required this.line,
    required this.bandColor,
    required this.marker,
    required this.textStyle,
    this.band,
  });

  final double value;
  final double drift;
  final double step;
  final int labelEvery;
  final String Function(double value) format;
  final Color ink;
  final Color line;
  final Color bandColor;
  final Color marker;
  final TextStyle textStyle;
  final TargetBand? band;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    // Onde fica, na tela, o número [v].
    double x(double v) => center + (v - value) / step * rulerStepWidth - drift;

    if (band case final band?) {
      canvas.drawRect(
        Rect.fromLTRB(x(band.min), 0, x(band.max), size.height),
        Paint()..color = bandColor,
      );
    }
    final border = Paint()
      ..color = line
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, 0), border)
      ..drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        border,
      );

    // Os traços, a partir do passo inteiro mais perto do valor.
    final base = (value / step).round();
    final half = (center / rulerStepWidth).ceil() + 2;
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 1.5;
    for (var i = base - half; i <= base + half; i++) {
      if (i < 0) continue;
      final v = i * step;
      final at = x(v);
      final major = i % labelEvery == 0;
      final height = major ? 28.0 : 15.0;
      canvas.drawLine(
        Offset(at, size.height),
        Offset(at, size.height - height),
        tick,
      );
      // O número em cima do traço maior, menos o que a marca cobre.
      if (major && (at - center).abs() > 18) {
        final text = TextPainter(
          text: TextSpan(text: format(v), style: textStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, Offset(at - text.width / 2, 8));
        text.dispose();
      }
    }

    // A marca dourada do meio.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(center - 1.5, 0, 3, size.height),
        const Radius.circular(2),
      ),
      Paint()..color = marker,
    );
  }

  @override
  bool shouldRepaint(RulerPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.drift != drift ||
      oldDelegate.step != step ||
      oldDelegate.band != band ||
      oldDelegate.ink != ink ||
      oldDelegate.bandColor != bandColor;
}
