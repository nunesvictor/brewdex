import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// O pacote e a xícara, no detalhe do grão (#77): as notas do pacote, com ✓
/// nas que você já sentiu, e o que você sentiu além delas. Sem notas do
/// pacote, só o que você sentiu.
class PackNotesCard extends StatelessWidget {
  const PackNotesCard({
    required this.packNotes,
    required this.tasted,
    super.key,
  });

  final List<Flavor> packNotes;
  final List<Flavor> tasted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    final matched = packNotes.where(tasted.contains).length;
    final others = [
      for (final flavor in tasted)
        if (!packNotes.contains(flavor)) flavor,
    ];
    Widget chips(List<Flavor> flavors, {bool marks = false}) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final flavor in flavors)
          Chip(
            avatar: marks && tasted.contains(flavor)
                ? const Icon(Icons.check, size: 16)
                : null,
            backgroundColor: marks && tasted.contains(flavor)
                ? scheme.primaryContainer
                : null,
            label: Text(flavorLabel(l10n, flavor)),
          ),
      ],
    );
    return Card(
      // A largura toda, como os outros quadros do grão.
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            if (packNotes.isNotEmpty) ...[
              Text(l10n.packNotesLabel, style: theme.textTheme.titleSmall),
              chips(packNotes, marks: true),
              Text(
                l10n.packNotesMatched(matched, packNotes.length),
                style: muted,
              ),
            ],
            if (others.isNotEmpty) ...[
              Text(
                packNotes.isEmpty ? l10n.tastedTitle : l10n.tastedAlso,
                style: packNotes.isEmpty
                    ? theme.textTheme.titleSmall
                    : theme.textTheme.bodyMedium,
              ),
              chips(others),
            ],
          ],
        ),
      ),
    );
  }
}
