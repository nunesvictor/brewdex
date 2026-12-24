import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a roda de sabores numa folha embaixo (#76) e devolve os ids
/// escolhidos, ou `null` se a pessoa desistir. Os grupos vêm abertos, um
/// embaixo do outro (#144), e as notas do pacote ([pack]) aparecem no alto.
/// Serve à extração e às notas do pacote (#77).
Future<List<String>?> pickFlavors(
  BuildContext context,
  List<String> chosen, {
  List<String> pack = const [],
}) => showModalBottomSheet<List<String>>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _FlavorPicker(initial: chosen, pack: pack),
);

class _FlavorPicker extends StatefulWidget {
  const _FlavorPicker({required this.initial, required this.pack});

  final List<String> initial;
  final List<String> pack;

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
    final pack = Flavor.fromIds(widget.pack);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    l10n.flavorWheelTitle,
                    style: AppFonts.numbers(theme.textTheme.titleLarge),
                  ),
                  if (pack.isNotEmpty)
                    Text(
                      l10n.flavorWheelFromPack(
                        pack.map((f) => flavorLabel(l10n, f)).join(', '),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              // A roda é curta: tudo montado de uma vez, para rolar sem
              // surpresas.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final group in FlavorGroup.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6),
                        child: MenuLabel(flavorGroupLabel(l10n, group)),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final flavor in Flavor.of(group))
                            FilterChip(
                              label: Text(flavorLabel(l10n, flavor)),
                              showCheckmark: false,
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
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: BigButton(
                label: l10n.flavorsDone,
                onPressed: () => Navigator.of(context).pop(_result),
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
