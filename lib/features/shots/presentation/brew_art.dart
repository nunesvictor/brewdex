import 'dart:math' as math;

import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:material_ui/material_ui.dart';

/// Os desenhos das escolhas do preparo (#142): o filtro como ele é e cada
/// bebida no seu copo. Como as ilustrações da #141, são desenhados em
/// código, nas cores do tema.
enum BrewArt {
  /// A cesta de 1 xícara: rasa, afunilando até um degrau estreito.
  basketOne(92, 60),

  /// A cesta de 2 xícaras: funda, de parede reta e fundo largo.
  basketTwo(92, 60),

  /// O fundo da cesta de parede simples, visto de cima: cheio de furinhos.
  wallSingle(66, 60),

  /// O fundo da cesta de parede dupla: um furo só.
  wallDouble(66, 60),

  /// Só o espresso: a xícara com crema.
  drinkPure(52, 44),

  /// Com água: o americano no copo alto.
  drinkWater(52, 44),

  /// Com leite: o cappuccino com o coração de latte art.
  drinkMilk(52, 44),

  /// Tônica: o copo com gelo e uma fatia de limão.
  drinkTonic(52, 44);

  BrewArt(this.width, this.height);

  /// O tamanho do desenho original.
  final double width;
  final double height;
}

/// O desenho do tamanho do filtro.
BrewArt basketArt(BasketSize size) => switch (size) {
  BasketSize.oneCup => BrewArt.basketOne,
  BasketSize.twoCups => BrewArt.basketTwo,
};

/// O desenho da parede do filtro.
BrewArt wallArt(BasketWall wall) => switch (wall) {
  BasketWall.singleWall => BrewArt.wallSingle,
  BasketWall.doubleWall => BrewArt.wallDouble,
};

/// Uma [BrewArt] no tamanho original, só de enfeite (o nome vem ao lado).
class BrewArtView extends StatelessWidget {
  const BrewArtView(this.art, {super.key});

  final BrewArt art;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: art.width,
      height: art.height,
      child: CustomPaint(painter: BrewArtPainter(art, ArtColors.of(context))),
    ),
  );
}

class BrewArtPainter extends CustomPainter {
  const BrewArtPainter(this.art, this.colors);

  final BrewArt art;
  final ArtColors colors;

  Paint _stroke(double width, [Color? color]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color ?? colors.ink;

  Paint _fill(Color color) => Paint()..color = color;

  Rect _oval(double cx, double cy, double rx, double ry) =>
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

  /// O metal da cesta: claro no meio, mais escuro nas beiradas.
  Paint _metal(Rect bounds) => Paint()
    ..shader = LinearGradient(
      colors: [
        Color.lerp(colors.cup, colors.ink, .25)!,
        colors.cup,
        Color.lerp(colors.cup, colors.ink, .25)!,
        Color.lerp(colors.cup, colors.ink, .45)!,
      ],
      stops: const [0, .35, .7, 1],
    ).createShader(bounds);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / art.width, size.height / art.height);
    switch (art) {
      case BrewArt.basketOne || BrewArt.basketTwo:
        _basket(canvas, two: art == BrewArt.basketTwo);
      case BrewArt.wallSingle || BrewArt.wallDouble:
        _bottom(canvas, double: art == BrewArt.wallDouble);
      case BrewArt.drinkPure:
        _cup(canvas, 24, 18, 1.25);
      case BrewArt.drinkWater:
        _tall(canvas, tonic: false);
      case BrewArt.drinkMilk:
        _cappuccino(canvas);
      case BrewArt.drinkTonic:
        _tall(canvas, tonic: true);
    }
    canvas.restore();
  }

  void _basket(Canvas canvas, {required bool two}) {
    canvas.translate(0, 4);
    const bounds = Rect.fromLTWH(8, 0, 76, 56);
    final metal = _metal(bounds);
    if (two) {
      final base = Path()
        ..moveTo(22, 50)
        ..lineTo(22, 55)
        ..quadraticBezierTo(46, 61, 70, 55)
        ..lineTo(70, 50);
      final body = Path()
        ..moveTo(10, 14)
        ..lineTo(16, 48)
        ..quadraticBezierTo(46, 56, 76, 48)
        ..lineTo(82, 14);
      canvas
        ..drawPath(base, metal)
        ..drawPath(base, _stroke(1.6))
        ..drawPath(body, metal)
        ..drawPath(body, _stroke(1.8));
    } else {
      final base = Path()
        ..moveTo(30, 40)
        ..lineTo(30, 47)
        ..quadraticBezierTo(46, 52, 62, 47)
        ..lineTo(62, 40);
      final body = Path()
        ..moveTo(8, 14)
        ..quadraticBezierTo(10, 32, 30, 40)
        ..quadraticBezierTo(46, 45, 62, 40)
        ..quadraticBezierTo(82, 32, 84, 14);
      canvas
        ..drawPath(base, metal)
        ..drawPath(base, _stroke(1.6))
        ..drawOval(_oval(46, 47, 16, 3), _stroke(1))
        ..drawPath(body, metal)
        ..drawPath(body, _stroke(1.8));
    }
    // A borda com o friso e o fundo por dentro.
    canvas
      ..drawOval(_oval(46, 14, 40, 10), _fill(colors.cup))
      ..drawOval(_oval(46, 14, 40, 10), _stroke(1.8))
      ..drawOval(_oval(46, 14, 34, 7.5), _fill(colors.cup))
      ..drawOval(_oval(46, 14, 34, 7.5), _stroke(1.2))
      ..drawOval(
        two ? _oval(46, 30, 26, 5) : _oval(46, 22, 20, 4),
        _fill(Color.lerp(colors.cup, colors.ink, .2)!),
      );
  }

  void _bottom(Canvas canvas, {required bool double}) {
    const c = Offset(33, 30);
    canvas
      ..drawCircle(c, 29, _fill(colors.cup))
      ..drawCircle(c, 29, _stroke(2.5))
      ..drawCircle(c, 25, _stroke(1, colors.ink.withValues(alpha: .4)));
    final hole = _fill(colors.ink);
    if (double) {
      canvas
        ..drawCircle(c, 2.6, hole)
        ..drawCircle(c, 20, _stroke(1, colors.ink.withValues(alpha: .5)));
      return;
    }
    for (final (radius, count) in [
      (0.0, 1),
      (7.0, 8),
      (14.0, 14),
      (21.0, 20),
    ]) {
      for (var i = 0; i < count; i++) {
        final a = 2 * math.pi * i / count;
        canvas.drawCircle(
          c + Offset(radius * math.cos(a), radius * math.sin(a)),
          1.4,
          hole,
        );
      }
    }
  }

  /// A xícara de espresso de lado, com pires e crema.
  void _cup(Canvas canvas, double x, double y, double scale) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(scale)
      ..drawOval(_oval(0, 17, 15, 3), _fill(colors.cup))
      ..drawOval(_oval(0, 17, 15, 3), _stroke(1.4))
      ..drawPath(
        Path()
          ..moveTo(11, 4)
          ..cubicTo(18, 3, 18, 12, 10, 12),
        _stroke(2.4),
      );
    final body = Path()
      ..moveTo(-11, 0)
      ..cubicTo(-11, 9, -7, 15, 0, 15)
      ..cubicTo(7, 15, 11, 9, 11, 0)
      ..close();
    canvas
      ..drawPath(body, _fill(colors.cup))
      ..drawPath(body, _stroke(1.5))
      ..drawOval(_oval(0, 0, 11, 2.6), _fill(colors.crema))
      ..drawOval(_oval(0, 0, 11, 2.6), _stroke(1.2))
      ..restore();
  }

  /// O copo alto: o americano, ou a tônica com gelo e limão.
  void _tall(Canvas canvas, {required bool tonic}) {
    final glass = Path()
      ..moveTo(14, 4)
      ..lineTo(38, 4)
      ..lineTo(35.5, 41)
      ..lineTo(16.5, 41)
      ..close();
    canvas.drawPath(glass, _fill(colors.cup));
    if (tonic) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(15.6, 18)
            ..lineTo(36.4, 18)
            ..lineTo(34.8, 41)
            ..lineTo(17.2, 41)
            ..close(),
          _fill(Color.lerp(colors.cup, colors.crema, .35)!),
        )
        ..drawPath(
          Path()
            ..moveTo(15.2, 12)
            ..lineTo(36.8, 12)
            ..lineTo(36.4, 18)
            ..lineTo(15.6, 18)
            ..close(),
          _fill(colors.bean),
        );
      for (final (x, y, a) in [(22.5, 25.5, -12.0), (30.5, 31.5, 10.0)]) {
        canvas
          ..save()
          ..translate(x, y)
          ..rotate(a * math.pi / 180);
        final ice = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 7),
          const Radius.circular(1.5),
        );
        canvas
          ..drawRRect(ice, _fill(Color.lerp(colors.cup, Colors.white, .7)!))
          ..drawRRect(ice, _stroke(.9))
          ..restore();
      }
      // A fatia de limão na borda.
      final lemon = Path()
        ..moveTo(33, 4)
        ..arcToPoint(const Offset(45, 10), radius: const Radius.circular(9))
        ..close();
      canvas
        ..drawPath(lemon, _fill(Color.lerp(colors.crema, Colors.yellow, .6)!))
        ..drawPath(lemon, _stroke(1.2));
    } else {
      canvas
        ..drawPath(
          Path()
            ..moveTo(15.2, 12)
            ..lineTo(36.8, 12)
            ..lineTo(34.8, 41)
            ..lineTo(17.2, 41)
            ..close(),
          _fill(colors.bean),
        )
        ..drawPath(
          Path()
            ..moveTo(15.2, 12)
            ..lineTo(36.8, 12)
            ..lineTo(36.5, 16)
            ..lineTo(15.5, 16)
            ..close(),
          _fill(colors.crema),
        );
    }
    canvas.drawPath(glass, _stroke(1.5));
  }

  void _cappuccino(Canvas canvas) {
    canvas
      ..drawOval(_oval(25, 38, 20, 4), _fill(colors.cup))
      ..drawOval(_oval(25, 38, 20, 4), _stroke(1.4))
      ..drawPath(
        Path()
          ..moveTo(40, 16)
          ..cubicTo(48, 15, 48, 28, 38, 28),
        _stroke(2.6),
      );
    final body = Path()
      ..moveTo(9, 13)
      ..cubicTo(9, 28, 16, 36, 25, 36)
      ..cubicTo(34, 36, 41, 28, 41, 13)
      ..close();
    canvas
      ..drawPath(body, _fill(colors.cup))
      ..drawPath(body, _stroke(1.5))
      ..drawOval(_oval(25, 13, 16, 4.5), _fill(colors.crema))
      ..drawOval(_oval(25, 13, 16, 4.5), _stroke(1.2))
      // O coração de latte art.
      ..drawPath(
        Path()
          ..moveTo(25, 16)
          ..cubicTo(20, 13, 19, 10, 22, 9.5)
          ..cubicTo(23.6, 9.2, 24.6, 10.3, 25, 11.3)
          ..cubicTo(25.4, 10.3, 26.4, 9.2, 28, 9.5)
          ..cubicTo(31, 10, 30, 13, 25, 16)
          ..close(),
        _fill(Color.lerp(colors.crema, Colors.white, .85)!),
      );
  }

  @override
  bool shouldRepaint(BrewArtPainter oldDelegate) =>
      oldDelegate.art != art || oldDelegate.colors != colors;
}
