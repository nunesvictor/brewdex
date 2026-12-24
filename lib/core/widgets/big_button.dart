import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// O botão principal grande (#141, #142): largo, alto e com o texto na
/// serifa, para tocar com a mão ocupada.
class BigButton extends StatelessWidget {
  const BigButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Antes do texto (o ▶ do "Começar", #143).
  final IconData? icon;

  /// Na cor de alerta: o que não dá para desfazer (trocar pelo backup, #148).
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = FilledButton.styleFrom(
      backgroundColor: danger ? scheme.error : null,
      foregroundColor: danger ? scheme.onError : null,
      minimumSize: const Size.fromHeight(58),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: AppFonts.numbers(const TextStyle(fontSize: 19)),
    );
    return switch (icon) {
      final icon? => FilledButton.icon(
        style: style,
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
      null => FilledButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      ),
    };
  }
}
