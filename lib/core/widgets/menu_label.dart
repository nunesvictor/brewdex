import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// O rótulo do "cardápio" (#141): caixa alta, letras espaçadas e a cor de
/// carimbo do tema. O torrefador no cartão do grão, o nome de uma seção.
class MenuLabel extends StatelessWidget {
  const MenuLabel(this.text, {this.textAlign, super.key});

  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    textAlign: textAlign,
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.8,
      color: AppColors.of(context).label,
    ),
  );
}

/// A régua pontilhada do "cardápio" (#141): separa as partes de um cartão.
class DottedRule extends StatelessWidget {
  const DottedRule({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 13,
    width: double.infinity,
    child: CustomPaint(
      painter: DottedRulePainter(Theme.of(context).colorScheme.outlineVariant),
    ),
  );
}

class DottedRulePainter extends CustomPainter {
  const DottedRulePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), paint);
    }
  }

  @override
  bool shouldRepaint(DottedRulePainter oldDelegate) =>
      oldDelegate.color != color;
}
