import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:material_ui/material_ui.dart';

/// Pergunta antes de algo que não dá para desfazer (v1.0.1, #171): uma
/// folha, como a de trocar pelo backup, com a pergunta na serifa, o aviso
/// num quadro na cor de alerta e o botão grande também nela. Devolve
/// `true` só no botão; o "Cancelar" e o toque fora devolvem `false`.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String action,
  String? body,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppFonts.numbers(theme.textTheme.titleLarge)),
              if (body != null) ...[
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.error),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(body),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              BigButton(
                label: action,
                danger: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(context.l10n.actionCancel),
              ),
            ],
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
