import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:material_ui/material_ui.dart';

/// Quanto resta no pacote, no detalhe do grão (#32): "Restam ~160 g", a
/// barra e quantas doses ainda saem. Quando não sai mais uma dose, sugere
/// arquivar ([onArchive]; `null` num grão já arquivado).
class BagLeftCard extends StatelessWidget {
  const BagLeftCard({required this.left, this.onArchive, super.key});

  final BagLeft left;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    l10n.bagLeft(left.leftGrams.round().toString()),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  l10n.bagOf(formatGramsShort(l10n, left.bagGrams)),
                  style: muted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: left.fraction,
                minHeight: 8,
                color: left.low ? scheme.error : scheme.primary,
                backgroundColor: scheme.outlineVariant,
              ),
            ),
            if ((left.doses, left.doseGrams) case (
              final doses?,
              final dose?,
            )) ...[
              const SizedBox(height: 8),
              Text(
                l10n.bagDoses(doses, formatGramsShort(l10n, dose)),
                style: muted,
              ),
            ],
            if (left.empty && onArchive != null) ...[
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.bagEmpty,
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: onArchive,
                    child: Text(l10n.actionArchive),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
