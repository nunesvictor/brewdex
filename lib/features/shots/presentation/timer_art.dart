import 'dart:math' as math;

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:material_ui/material_ui.dart';

/// O desenho do cronômetro (#143): a xícara vista de cima, num pires, com a
/// crema crescendo (ou, no coado, a jarra enchendo), dentro do anel que
/// enche com o tempo. A faixa dourada do anel é o alvo.
class TimerArt extends StatelessWidget {
  const TimerArt({
    required this.progress,
    required this.target,
    required this.fill,
    required this.method,
    required this.size,
    super.key,
  });

  /// Quanto do anel já encheu: 0 a 1 (uma volta).
  final double progress;

  /// A faixa do alvo, em fração da volta.
  final ({double start, double end}) target;

  /// Quanto de café já tem na xícara (ou na jarra): 0 a 1.
  final double fill;

  /// O desenho do meio: a xícara, a jarra do coado ou a prensa.
  final BrewMethod method;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: TimerArtPainter(
          progress: progress,
          target: target,
          fill: fill,
          method: method,
          colors: ArtColors.of(context),
          gold: AppColors.of(context).highlight,
        ),
      ),
    ),
  );
}

class TimerArtPainter extends CustomPainter {
  const TimerArtPainter({
    required this.progress,
    required this.target,
    required this.fill,
    required this.method,
    required this.colors,
    required this.gold,
  });

  final double progress;
  final ({double start, double end}) target;
  final double fill;

  /// O desenho do meio: a xícara, a jarra do coado ou a prensa.
  final BrewMethod method;
  final ArtColors colors;
  final Color gold;

  static const double _top = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 12;
    final ink = colors.ink;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink;
    final ring = Rect.fromCircle(center: c, radius: r);

    // O anel: o trilho, a faixa do alvo e o tempo que passou.
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = Color.lerp(colors.cup, ink, .12)!,
      )
      ..drawArc(
        ring,
        _top + target.start * 2 * math.pi,
        (target.end - target.start) * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..color = gold.withValues(alpha: .55),
      );
    if (progress > 0) {
      canvas.drawArc(
        ring,
        _top,
        progress.clamp(0, 1) * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = ink,
      );
    }

    final cup = Paint()..color = colors.cup;
    if (method == BrewMethod.frenchPress) {
      // A prensa vista de cima (#138): o copo de vidro com a alça, a tampa
      // e o êmbolo no meio. O café escurece com a infusão.
      final glass = r * .58;
      canvas
        ..drawLine(
          c + Offset(glass, 0),
          c + Offset(glass + r * .16, 0),
          Paint()
            ..color = ink
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(c, glass, cup)
        ..drawCircle(
          c,
          glass * .9,
          Paint()
            ..color = Color.lerp(
              colors.crema,
              colors.coffee,
              fill.clamp(0, 1),
            )!.withValues(alpha: fill > 0 ? 1 : 0),
        )
        ..drawCircle(c, glass, line..strokeWidth = 2.2)
        ..drawCircle(c, glass * .9, line..strokeWidth = 1)
        ..drawCircle(c, r * .1, cup)
        ..drawCircle(c, r * .1, line..strokeWidth = 2);
      return;
    }
    if (method == BrewMethod.pourOver) {
      // A jarra vista de cima: a boca, a alça e o café subindo.
      final mouth = r * .62;
      canvas
        ..drawLine(
          c + Offset(mouth, 0),
          c + Offset(mouth + r * .14, 0),
          Paint()
            ..color = ink
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(c, mouth, cup)
        ..drawCircle(c, mouth, line..strokeWidth = 2.2);
      if (fill > 0) {
        final coffee = mouth * .82 * fill.clamp(0, 1);
        canvas.drawCircle(c, coffee, Paint()..color = colors.coffee);
        if (fill > .2) {
          canvas.drawCircle(
            c,
            r * .06,
            Paint()..color = Color.lerp(colors.coffee, Colors.black, .35)!,
          );
        }
      }
      return;
    }

    // O pires, a xícara com a alça e a crema crescendo.
    final saucer = r * .78;
    final mouth = r * .44;
    canvas
      ..drawCircle(c, saucer, cup)
      ..drawCircle(c, saucer, line..strokeWidth = 1.2)
      ..drawCircle(c, r * .62, line..strokeWidth = 1)
      ..drawLine(
        c + Offset(mouth, 0),
        c + Offset(mouth + r * .17, 0),
        Paint()
          ..color = ink
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(c, mouth, cup)
      ..drawCircle(c, mouth, line..strokeWidth = 2.2);
    if (fill > 0) {
      final coffee = mouth * .86 * fill.clamp(0, 1);
      final light = Color.lerp(colors.crema, Colors.white, .3)!;
      canvas
        ..drawCircle(c, coffee, Paint()..color = colors.coffee)
        ..drawCircle(
          c,
          coffee * .86,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.25, -.3),
              colors: [light, colors.crema, colors.coffee],
              stops: const [0, .6, 1],
            ).createShader(Rect.fromCircle(center: c, radius: coffee * .86)),
        )
        // O desenho da crema: um fio claro.
        ..drawArc(
          Rect.fromCircle(center: c, radius: coffee * .5),
          math.pi * 1.1,
          math.pi * .8,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = light.withValues(alpha: .8),
        );
    }
  }

  @override
  bool shouldRepaint(TimerArtPainter old) =>
      old.progress != progress ||
      old.target != target ||
      old.fill != fill ||
      old.method != method ||
      old.colors != colors ||
      old.gold != gold;
}
