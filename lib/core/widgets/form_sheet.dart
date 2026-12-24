import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:material_ui/material_ui.dart';

/// Abre uma folha de cadastro curto (v1.0.1, #171): o moedor, o leite. Ela
/// sobe junto com o teclado. Devolve o que o [builder] der no `pop`.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: builder,
);

/// O corpo da folha de cadastro: o título pequeno em cima, os campos, o
/// botão grande de salvar e o "Cancelar".
class FormSheet extends StatelessWidget {
  const FormSheet({
    required this.title,
    required this.children,
    required this.onSave,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      // O teclado empurra a folha para cima.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuLabel(title),
              const SizedBox(height: 12),
              ...children,
              const SizedBox(height: 16),
              BigButton(label: l10n.actionSave, onPressed: onSave),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.actionCancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
