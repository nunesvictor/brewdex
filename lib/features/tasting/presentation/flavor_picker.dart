import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a roda de sabores numa folha embaixo (#76) e devolve os ids
/// escolhidos, ou `null` se a pessoa desistir. Os grupos vêm primeiro;
/// tocar num grupo mostra os sabores dele. Serve à extração e às notas do
/// pacote (#77).
Future<List<String>?> pickFlavors(BuildContext context, List<String> chosen) =>
    showModalBottomSheet<List<String>>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FlavorPicker(initial: chosen),
    );

class _FlavorPicker extends StatefulWidget {
  const _FlavorPicker({required this.initial});

  final List<String> initial;

  @override
  State<_FlavorPicker> createState() => _FlavorPickerState();
}

class _FlavorPickerState extends State<_FlavorPicker> {
  late final Set<Flavor> _chosen = {...Flavor.fromIds(widget.initial)};

  /// Os ids na ordem da roda; os desconhecidos de antes (de uma versão nova)
  /// continuam no fim, para não se perderem.
  List<String> get _result => [
    for (final flavor in Flavor.values)
      if (_chosen.contains(flavor)) flavor.name,
    for (final id in widget.initial)
      if (!Flavor.values.any((f) => f.name == id)) id,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.flavorsLabel,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(_result),
                    child: Text(l10n.flavorsDone),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  for (final group in FlavorGroup.values)
                    ExpansionTile(
                      title: Text(flavorGroupLabel(l10n, group)),
                      subtitle: switch (Flavor.of(group)
                          .where(_chosen.contains)
                          .length) {
                        0 => null,
                        final count => Text(l10n.flavorsChosen(count)),
                      },
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final flavor in Flavor.of(group))
                              FilterChip(
                                label: Text(flavorLabel(l10n, flavor)),
                                selected: _chosen.contains(flavor),
                                onSelected: (on) => setState(
                                  () => on
                                      ? _chosen.add(flavor)
                                      : _chosen.remove(flavor),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Os sabores escolhidos como etiquetas (cada uma com ✕) e o botão que abre
/// a roda (#76, #77).
class FlavorChips extends StatelessWidget {
  const FlavorChips({
    required this.ids,
    required this.onChanged,
    this.chooseLabel,
    super.key,
  });

  final List<String> ids;
  final ValueChanged<List<String>> onChanged;

  /// O texto do botão; sem ele, "Escolher sabores".
  final String? chooseLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final flavor in Flavor.fromIds(ids))
          InputChip(
            label: Text(flavorLabel(l10n, flavor)),
            deleteButtonTooltipMessage: l10n.flavorRemove(
              flavorLabel(l10n, flavor),
            ),
            onDeleted: () => onChanged([
              for (final id in ids)
                if (id != flavor.name) id,
            ]),
          ),
        ActionChip(
          avatar: const Icon(Icons.add, size: 18),
          label: Text(chooseLabel ?? l10n.flavorsChoose),
          onPressed: () async {
            final picked = await pickFlavors(context, ids);
            if (picked != null) onChanged(picked);
          },
        ),
      ],
    );
  }
}
