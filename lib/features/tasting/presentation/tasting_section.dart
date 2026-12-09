import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_picker.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// O que se sentiu na xícara (#76): acidez, doçura, amargor e corpo, e os
/// sabores. Tudo opcional; tocar de novo numa escolha tira a escolha.
class TastingSection extends StatelessWidget {
  const TastingSection({
    required this.levels,
    required this.onLevel,
    required this.flavors,
    required this.onFlavors,
    super.key,
  });

  final Map<TasteAttribute, TasteLevel?> levels;
  final void Function(TasteAttribute attribute, TasteLevel? level) onLevel;
  final List<String> flavors;
  final ValueChanged<List<String>> onFlavors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text.rich(
              TextSpan(
                text: l10n.tastingTitle,
                style: theme.textTheme.titleSmall,
                children: [
                  TextSpan(
                    text: '  ${l10n.tastingOptional}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            for (final attribute in TasteAttribute.values)
              Row(
                children: [
                  SizedBox(
                    width: 76,
                    child: Text(tasteAttributeLabel(l10n, attribute)),
                  ),
                  Expanded(
                    child: SegmentedButton<TasteLevel>(
                      showSelectedIcon: false,
                      emptySelectionAllowed: true,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        for (final level in TasteLevel.values)
                          ButtonSegment(
                            value: level,
                            // "Encorpado" não cabe inteiro em 390 px:
                            // encolhe em vez de quebrar a linha.
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tasteLevelLabel(l10n, attribute, level),
                                maxLines: 1,
                              ),
                            ),
                          ),
                      ],
                      selected: {?levels[attribute]},
                      onSelectionChanged: (chosen) =>
                          onLevel(attribute, chosen.firstOrNull),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 2),
            Text(l10n.flavorsLabel),
            FlavorChips(ids: flavors, onChanged: onFlavors),
          ],
        ),
      ),
    );
  }
}
