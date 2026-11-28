import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:material_ui/material_ui.dart';

/// Pede o nome de um moedor (novo ou renomeado). Devolve o nome, ou `null`
/// se cancelou. [check] confere o nome antes de fechar: o erro aparece no
/// próprio campo.
Future<String?> showGrinderNameDialog(
  BuildContext context, {
  required String title,
  required GrinderNameProblem? Function(String name) check,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      GrinderNameDialog(title: title, check: check, initial: initial),
);

class GrinderNameDialog extends StatefulWidget {
  const GrinderNameDialog({
    required this.title,
    required this.check,
    this.initial = '',
    super.key,
  });

  final String title;
  final GrinderNameProblem? Function(String name) check;
  final String initial;

  @override
  State<GrinderNameDialog> createState() => _GrinderNameDialogState();
}

class _GrinderNameDialogState extends State<GrinderNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  GrinderNameProblem? _problem;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final problem = widget.check(_controller.text);
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        // Ao digitar de novo, o erro some até o próximo "Salvar".
        onChanged: (_) {
          if (_problem != null) setState(() => _problem = null);
        },
        decoration: InputDecoration(
          labelText: l10n.grinderNameLabel,
          errorText: switch (_problem) {
            GrinderNameProblem.empty => l10n.grinderNameEmpty,
            GrinderNameProblem.duplicate => l10n.grinderNameDuplicate,
            null => null,
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        TextButton(onPressed: _save, child: Text(l10n.actionSave)),
      ],
    );
  }
}
