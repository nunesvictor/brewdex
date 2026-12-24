import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:material_ui/material_ui.dart';

// As folhas de escolha e de texto (#146), de todos os formulários: a regra
// dos campos (v1.0.1) está em docs/campos.md.

/// Uma opção da folha de escolha: o valor, o nome e uma frase.
typedef Choice<T> = ({T value, String label, String hint});

/// A folha de escolha (#146): as opções explicadas numa frase, a escolhida
/// marcada, e "Pronto". Devolve a escolha (`value` nulo é o [unknown], "não
/// sei" ou "nenhum"), ou `null` se a folha foi fechada sem "Pronto". Sem
/// [unknown], não há essa opção. A [action] fica no fim, fora das opções:
/// fecha a folha e faz outra coisa (o "Novo leite…").
Future<({T? value})?> pickChoice<T>(
  BuildContext context, {
  required String title,
  required T? current,
  required List<Choice<T>> options,
  String? unknown,
  ({String label, VoidCallback onTap})? action,
}) => showModalBottomSheet<({T? value})>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ChoiceSheet<T>(
    title: title,
    current: current,
    unknown: unknown,
    options: options,
    action: action,
  ),
);

class _ChoiceSheet<T> extends StatefulWidget {
  const _ChoiceSheet({
    required this.title,
    required this.current,
    required this.unknown,
    required this.options,
    required this.action,
  });

  final String title;
  final T? current;
  final String? unknown;
  final List<Choice<T>> options;
  final ({String label, VoidCallback onTap})? action;

  @override
  State<_ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T> extends State<_ChoiceSheet<T>> {
  late T? _chosen = widget.current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final action = widget.action;
    Widget tile(T? value, String label, String? hint) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: hint == null || hint.isEmpty ? null : Text(hint),
      selected: _chosen == value,
      trailing: _chosen == value ? const Icon(Icons.check) : null,
      onTap: () => setState(() => _chosen = value),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuLabel(widget.title),
              const SizedBox(height: 4),
              for (final option in widget.options) ...[
                tile(option.value, option.label, option.hint),
                const Divider(height: 1),
              ],
              if (widget.unknown case final unknown?) tile(null, unknown, null),
              if (action != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.add),
                  title: Text(action.label),
                  onTap: () {
                    Navigator.of(context).pop();
                    action.onTap();
                  },
                ),
              const SizedBox(height: 12),
              BigButton(
                label: l10n.choiceDone,
                onPressed: () => Navigator.of(context).pop((value: _chosen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A folha de um texto do rótulo (#146): a origem, a variedade. O
/// teclado já aberto e as sugestões de antes. Devolve o texto, ou `null` se
/// a folha foi fechada sem "Pronto".
Future<String?> pickText(
  BuildContext context, {
  required String title,
  required String current,
  String? hint,
  List<String> suggestions = const [],
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _TextSheet(
    title: title,
    current: current,
    hint: hint,
    suggestions: suggestions,
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.current,
    required this.hint,
    required this.suggestions,
  });

  final String title;
  final String current;
  final String? hint;
  final List<String> suggestions;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(_text.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typed = _text.text.trim().toLowerCase();
    // As de antes que combinam com o que foi digitado, menos a idêntica.
    final suggestions = widget.suggestions
        .where((s) => s.toLowerCase().contains(typed))
        .where((s) => s.toLowerCase() != typed)
        .take(8);
    return Padding(
      // A folha sobe junto com o teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuLabel(widget.title),
              const SizedBox(height: 8),
              TextField(
                controller: _text,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _done(),
                decoration: InputDecoration(hintText: widget.hint),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final suggestion in suggestions)
                      ActionChip(
                        label: Text(suggestion),
                        onPressed: () => Navigator.of(context).pop(suggestion),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              BigButton(label: l10n.choiceDone, onPressed: _done),
            ],
          ),
        ),
      ),
    );
  }
}
