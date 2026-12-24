import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/form_sheet.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:material_ui/material_ui.dart';

/// Pede o nome e o tipo de um leite (novo ou editado). Devolve o rascunho,
/// ou `null` se cancelou. [check] confere o nome antes de fechar: o erro
/// aparece no próprio campo. Abre de Ajustes → Leites e, no preparo (#94),
/// do "Novo leite…".
Future<MilkDraft?> showMilkDialog(
  BuildContext context, {
  required String title,
  required MilkNameProblem? Function(String name) check,
  MilkDraft initial = (name: '', kind: MilkKind.whole, lactoseFree: false),
}) => showFormSheet<MilkDraft>(
  context,
  builder: (_) => MilkDialog(title: title, check: check, initial: initial),
);

class MilkDialog extends StatefulWidget {
  const MilkDialog({
    required this.title,
    required this.check,
    required this.initial,
    super.key,
  });

  final String title;
  final MilkNameProblem? Function(String name) check;
  final MilkDraft initial;

  @override
  State<MilkDialog> createState() => _MilkDialogState();
}

class _MilkDialogState extends State<MilkDialog> {
  late final _name = TextEditingController(text: widget.initial.name);
  late MilkKind? _kind = widget.initial.kind;
  late bool _lactoseFree = widget.initial.lactoseFree;
  MilkNameProblem? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final problem = widget.check(_name.text);
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    Navigator.of(context)
        .pop((name: _name.text.trim(), kind: _kind, lactoseFree: _lactoseFree));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheet(
      title: widget.title,
      onSave: _save,
      children: [
        TextField(
          controller: _name,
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
              MilkNameProblem.empty => l10n.grinderNameEmpty,
              MilkNameProblem.duplicate => l10n.milkNameDuplicate,
              null => null,
            },
          ),
        ),
        const SizedBox(height: 16),
        // O tipo: cinco opções à vista, sem abrir outra folha por cima.
        Text(l10n.milkKindLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final kind in MilkKind.values)
              ChoiceChip(
                label: Text(milkKindLabel(l10n, kind)),
                selected: kind == _kind,
                onSelected: (_) => setState(() => _kind = kind),
              ),
          ],
        ),
        // De qualquer tipo, menos o vegetal, que não tem lactose (#118).
        if (_kind != MilkKind.plant) ...[
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.milkLactoseFreeLabel),
            subtitle: Text(l10n.milkLactoseFreeHint),
            value: _lactoseFree,
            onChanged: (value) => setState(() => _lactoseFree = value),
          ),
        ],
      ],
    );
  }
}
