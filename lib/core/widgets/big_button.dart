import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// O botão principal grande (#141, #142): largo, alto e com o texto na
/// serifa, para tocar com a mão ocupada.
class BigButton extends StatelessWidget {
  const BigButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(58),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: AppFonts.numbers(const TextStyle(fontSize: 19)),
    );
    return FilledButton(style: style, onPressed: onPressed, child: Text(label));
  }
}
