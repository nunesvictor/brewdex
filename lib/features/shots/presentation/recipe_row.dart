import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/dial.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:material_ui/material_ui.dart';

/// Uma linha da receita como num cardápio (#142): o nome, o pontilhado e o
/// valor na serifa. O ponto dourado marca o que mudou.
class RecipeRow extends StatelessWidget {
  const RecipeRow({
    required this.label,
    required this.value,
    this.onTap,
    this.detail = '',
    this.changed = false,
    this.error = false,
    super.key,
  });

  final String label;

  /// O valor; vazio, um traço.
  final String value;

  /// Depois do valor: a unidade, a proporção, o moedor.
  final String detail;
  final bool changed;
  final bool error;

  /// Tocar abre o dial grande; sem ele, a linha só informa.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = value.isEmpty ? '—' : value;
    final labelStyle = theme.textTheme.bodyLarge?.copyWith(
      color: error ? scheme.error : null,
    );
    final valueStyle = AppFonts.numbers(theme.textTheme.titleMedium);
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final scaler = MediaQuery.textScalerOf(context);
    double width(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // O que a linha pede inteira: os três textos, os espaços e um pouco de
    // pontilhado.
    final natural =
        width(label, labelStyle) +
        width(shown, valueStyle) +
        width(detail, detailStyle) +
        (changed ? 12 : 0) +
        52;
    return Semantics(
      button: onTap != null,
      label: label,
      value: [shown, detail].where((s) => s.isNotEmpty).join(' '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Cabe: cada parte com a largura dela. Não cabe (fonte
              // grande, tela estreita): um teto para cada, com reticências.
              final fits = natural <= constraints.maxWidth;
              double cap(double share) =>
                  fits ? double.infinity : constraints.maxWidth * share;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: cap(.34)),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ),
                  if (changed) ...[
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ChangedDot(color: AppColors.of(context).highlight),
                    ),
                  ],
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: DottedRule(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Cada parte tem um teto: com fonte grande, a linha encolhe
                  // com reticências em vez de estourar.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: cap(.32)),
                    child: Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: cap(.22)),
                      child: Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detailStyle,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
