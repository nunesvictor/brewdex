import 'dart:math' as math;

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// As ilustrações de café do tema da cafeteria (#141): traço fino de tinta,
/// com o café e a crema pintados. Desenhadas em código, nas cores do tema
/// (claro e escuro), a partir dos desenhos do mock (viewBox 150×120).
///
/// Regra do usuário: o café tem que parecer café. Cada objeto é um que
/// qualquer pessoa reconhece.
enum CoffeeArt {
  /// A xícara de espresso, com pires, crema e vapor.
  espresso,

  /// O suporte cônico do coado, com as nervuras, sobre a jarra.
  pourOver,

  /// A prensa francesa (#138): o copo de vidro com o café e a crema, o
  /// êmbolo, a tampa e a alça.
  frenchPress,
}

/// Uma [CoffeeArt] com [width] de largura (a altura é 4/5 dela). Com
/// [semanticLabel], o leitor de tela diz o que é; sem, é só enfeite.
class CoffeeArtView extends StatelessWidget {
  const CoffeeArtView(
    this.art, {
    required this.width,
    this.semanticLabel,
    super.key,
  });

  final CoffeeArt art;
  final double width;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    image: semanticLabel != null,
    excludeSemantics: true,
    child: SizedBox(
      width: width,
      height: width * 0.8,
      child: CustomPaint(painter: CoffeeArtPainter(art, ArtColors.of(context))),
    ),
  );
}

/// As cores de uma ilustração, tiradas do tema: a tinta é o texto, a louça
/// é a folha dos cartões e o café, o grão e a crema vêm da paleta.
@immutable
class ArtColors {
  const ArtColors({
    required this.ink,
    required this.cup,
    required this.coffee,
    required this.crema,
    required this.bean,
  });

  factory ArtColors.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    return ArtColors(
      ink: scheme.onSurface,
      cup: scheme.surfaceContainerLow,
      coffee: colors.coffee,
      crema: colors.crema,
      bean: colors.bean,
    );
  }

  final Color ink;
  final Color cup;
  final Color coffee;
  final Color crema;
  final Color bean;

  /// O sulco do grão: o próprio grão, bem mais escuro.
  Color get beanLine => Color.lerp(bean, Colors.black, 0.6)!;

  @override
  bool operator ==(Object other) =>
      other is ArtColors &&
      other.ink == ink &&
      other.cup == cup &&
      other.coffee == coffee &&
      other.crema == crema &&
      other.bean == bean;

  @override
  int get hashCode => Object.hash(ink, cup, coffee, crema, bean);
}

class CoffeeArtPainter extends CustomPainter {
  const CoffeeArtPainter(this.art, this.colors);

  final CoffeeArt art;
  final ArtColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    // Os desenhos são de 150×120; o resto é escala.
    canvas
      ..save()
      ..scale(size.width / 150, size.height / 120);
    switch (art) {
      case CoffeeArt.espresso:
        _espresso(canvas);
      case CoffeeArt.pourOver:
        _pourOver(canvas);
      case CoffeeArt.frenchPress:
        _frenchPress(canvas);
    }
    canvas.restore();
  }

  Paint _stroke(double width, [double opacity = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = colors.ink.withValues(alpha: opacity);

  Paint _fill(Color color) => Paint()..color = color;

  /// Preenche e contorna [path] (a louça).
  void _cup(Canvas canvas, Path path, {double width = 2}) => canvas
    ..drawPath(path, _fill(colors.cup))
    ..drawPath(path, _stroke(width));

  Path _oval(double cx, double cy, double rx, double ry) => Path()
    ..addOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
    );

  void _espresso(Canvas canvas) {
    // O vapor.
    for (final (x, y) in [(58.0, 30.0), (74.0, 26.0), (90.0, 30.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..cubicTo(x - 5, y - 7, x + 5, y - 10, x, y - 18),
        _stroke(1.6, 0.7),
      );
    }
    // O pires.
    _cup(canvas, _oval(75, 104, 62, 11));
    canvas.drawPath(_oval(75, 102, 30, 5), _stroke(1.2, 0.5));
    // A asa: um traço grosso de tinta com o miolo da louça.
    final handle = Path()
      ..moveTo(112, 58)
      ..cubicTo(132, 54, 134, 80, 106, 84);
    canvas
      ..drawPath(handle, _stroke(6))
      ..drawPath(
        handle,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..color = colors.cup,
      );
    // O corpo da xícara e um reflexo.
    _cup(
      canvas,
      Path()
        ..moveTo(36, 48)
        ..cubicTo(36, 78, 50, 100, 75, 100)
        ..cubicTo(100, 100, 114, 78, 114, 48)
        ..close(),
    );
    canvas.drawPath(
      Path()
        ..moveTo(44, 66)
        ..cubicTo(48, 84, 58, 94, 66, 96),
      _stroke(1.2, 0.35),
    );
    // A boca e a crema.
    _cup(canvas, _oval(75, 48, 39, 10));
    final crema = Rect.fromCenter(
      center: const Offset(75, 49),
      width: 66,
      height: 14,
    );
    canvas
      ..drawOval(
        crema,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.16, -0.2),
            radius: 0.7,
            colors: [
              Color.lerp(colors.crema, Colors.white, 0.4)!,
              colors.crema,
              Color.lerp(colors.crema, Colors.black, 0.45)!,
            ],
            stops: const [0, 0.5, 1],
          ).createShader(crema),
      )
      ..drawPath(
        Path()
          ..moveTo(58, 48)
          ..quadraticBezierTo(68, 44, 80, 48)
          ..quadraticBezierTo(92, 52, 96, 49),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Color.lerp(
            colors.crema,
            Colors.white,
            0.6,
          )!.withValues(alpha: 0.8),
      );
  }

  void _pourOver(Canvas canvas) {
    // O suporte cônico, com as nervuras e a borda.
    _cup(
      canvas,
      Path()
        ..moveTo(30, 22)
        ..lineTo(120, 22)
        ..lineTo(90, 74)
        ..lineTo(60, 74)
        ..close(),
    );
    for (final (top, bottom) in [
      (38.0, 64.0),
      (52.0, 70.0),
      (98.0, 80.0),
      (112.0, 86.0),
    ]) {
      canvas.drawLine(Offset(top, 22), Offset(bottom, 68), _stroke(1.1, 0.45));
    }
    canvas
      ..drawLine(const Offset(30, 22), const Offset(120, 22), _stroke(3))
      ..drawPath(
        Path()
          ..moveTo(120, 30)
          ..cubicTo(134, 32, 134, 52, 110, 56),
        _stroke(3),
      );
    // A base, o pingo e a jarra com o café.
    _cup(canvas, _oval(75, 76, 26, 5));
    canvas.drawLine(
      const Offset(75, 80),
      const Offset(75, 88),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = colors.coffee,
    );
    final server = Path()
      ..moveTo(44, 86)
      ..lineTo(106, 86)
      ..lineTo(102, 110)
      ..quadraticBezierTo(101, 115, 96, 115)
      ..lineTo(54, 115)
      ..quadraticBezierTo(49, 115, 48, 110)
      ..close();
    canvas
      ..drawPath(server, _fill(colors.cup.withValues(alpha: 0.6)))
      ..drawPath(
        Path()
          ..moveTo(47, 100)
          ..lineTo(103, 100)
          ..lineTo(101.6, 110)
          ..quadraticBezierTo(101, 114.5, 95.5, 115)
          ..lineTo(54.5, 115)
          ..quadraticBezierTo(49, 114.5, 48.4, 110)
          ..close(),
        _fill(colors.coffee),
      )
      ..drawPath(server, _stroke(2));
  }

  void _frenchPress(Canvas canvas) {
    // O êmbolo, com o botão em cima.
    canvas.drawLine(const Offset(75, 4), const Offset(75, 30), _stroke(3));
    _cup(canvas, _oval(75, 6, 5, 5));
    // A tampa.
    _cup(
      canvas,
      Path()
        ..moveTo(48, 28)
        ..lineTo(102, 28)
        ..lineTo(98, 34)
        ..lineTo(52, 34)
        ..close(),
    );
    // O copo de vidro, com o café, a crema e o filtro do êmbolo.
    final glass = RRect.fromLTRBR(50, 34, 100, 110, const Radius.circular(4));
    canvas
      ..drawRRect(glass, _fill(colors.cup.withValues(alpha: 0.6)))
      ..drawRect(const Rect.fromLTWH(52, 58, 46, 50), _fill(colors.coffee))
      ..drawRect(
        const Rect.fromLTWH(52, 52, 46, 7),
        _fill(colors.crema.withValues(alpha: 0.85)),
      )
      ..drawLine(const Offset(53, 46), const Offset(97, 46), _stroke(2))
      ..drawRRect(glass, _stroke(2))
      // A alça e a base.
      ..drawPath(
        Path()
          ..moveTo(100, 44)
          ..lineTo(110, 44)
          ..arcToPoint(const Offset(116, 50), radius: const Radius.circular(6))
          ..lineTo(116, 86)
          ..arcToPoint(const Offset(110, 92), radius: const Radius.circular(6))
          ..lineTo(100, 92),
        _stroke(5),
      )
      ..drawLine(const Offset(44, 110), const Offset(106, 110), _stroke(3));
  }

  @override
  bool shouldRepaint(CoffeeArtPainter oldDelegate) =>
      oldDelegate.art != art || oldDelegate.colors != colors;
}

/// Grãos de café com o sulco, pintados (#141): [count] grãos, de 1 (o
/// ícone da aba Grãos) a 3 (o enfeite do detalhe do grão).
class CoffeeBeans extends StatelessWidget {
  const CoffeeBeans({this.count = 3, this.size = 24, super.key})
    : assert(count >= 1 && count <= 3, 'de 1 a 3 grãos');

  final int count;

  /// A altura; a largura cresce com o número de grãos.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: count == 1 ? size : size * 70 / 40,
      height: size,
      child: CustomPaint(
        painter: CoffeeBeansPainter(count, ArtColors.of(context)),
      ),
    ),
  );
}

class CoffeeBeansPainter extends CustomPainter {
  const CoffeeBeansPainter(this.count, this.colors);

  final int count;
  final ArtColors colors;

  /// Onde fica cada grão no desenho de 70×40 (e o de 24×24, para um só).
  static const List<({double x, double y, double angle, double scale})>
  _cluster = [
    (x: 16.0, y: 22.0, angle: -25.0, scale: 1.0),
    (x: 38.0, y: 14.0, angle: 20.0, scale: 1.0),
    (x: 56.0, y: 26.0, angle: 70.0, scale: 0.9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final beans = count == 1
        ? [(x: 12.0, y: 12.0, angle: -35.0, scale: 0.95)]
        : _cluster.take(count);
    canvas.scale(size.height / (count == 1 ? 24 : 40));
    for (final b in beans) {
      canvas
        ..save()
        ..translate(b.x, b.y)
        ..rotate(b.angle * math.pi / 180)
        ..scale(b.scale)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 22, height: 15),
          Paint()..color = colors.bean,
        )
        ..drawPath(
          Path()
            ..moveTo(-9, 0)
            ..cubicTo(-5, -3, -3, 3, 0, 0)
            ..cubicTo(3, -3, 5, 3, 9, 0),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round
            ..color = colors.beanLine,
        )
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CoffeeBeansPainter oldDelegate) =>
      oldDelegate.count != count || oldDelegate.colors != colors;
}
