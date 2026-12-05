import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// A receita de referência em uma linha: "18 g → 36 g em 28 s"; no coado,
/// "30 g → 480 g em 3:45" (ou sem o tempo).
String referenceRecipe(AppLocalizations l10n, Shot shot) {
  final dose = formatGramsShort(l10n, shot.doseGrams);
  final out = formatGramsShort(l10n, shot.yieldGrams);
  return switch ((shot.method, shot.timeSeconds)) {
    (BrewMethod.espresso, final seconds) => l10n.referenceRecipe(
      dose,
      out,
      seconds ?? 0,
    ),
    (BrewMethod.pourOver, final seconds?) => l10n.pourOverReferenceRecipe(
      dose,
      out,
      formatMinSec(seconds),
    ),
    (BrewMethod.pourOver, null) => l10n.pourOverRecipe(dose, out),
  };
}

/// O que vai embaixo da receita: moedor e regulagem, o filtro (#33) e a
/// proporção ("Kingrinder K6 na 12 · 1 xícara, parede simples · 1:2,0").
/// Sem a temperatura (decidido no mock da #9).
String referenceDetails(AppLocalizations l10n, BrewData data, Shot shot) =>
    [?shotSetup(l10n, data, shot), formatRatio(l10n, shot.ratio)].join(' · ');

/// O selo dourado "Referência".
class ReferenceBadge extends StatelessWidget {
  const ReferenceBadge({super.key, this.small = false});

  /// Menor, no cartão da extração.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.highlightContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 10,
          vertical: small ? 2 : 4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: small ? 12 : 14, color: colors.highlight),
            const SizedBox(width: 4),
            Text(
              context.l10n.referenceBadge,
              style: TextStyle(
                fontSize: small ? 12 : 13,
                fontWeight: FontWeight.w500,
                color: colors.onHighlightContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// O cartão da receita de referência, no topo do grão, com o botão Repetir.
class ReferenceCard extends StatelessWidget {
  const ReferenceCard({
    required this.beanId,
    required this.shot,
    required this.data,
    super.key,
  });

  final String beanId;
  final Shot shot;
  final BrewData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: colors.highlightContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.star, size: 16, color: colors.highlight),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.referenceTitleMethod(methodLabel(l10n, shot.method)),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.onHighlightContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              referenceRecipe(l10n, shot),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onHighlightContainer,
              ),
            ),
            Text(
              referenceDetails(l10n, data, shot),
              style: TextStyle(color: colors.onHighlightContainer),
            ),
            // Os sabores da receita de referência (#76).
            if (flavorsLine(l10n, shot.flavors) case final flavors
                when flavors.isNotEmpty)
              Text(
                flavors,
                style: TextStyle(color: colors.onHighlightContainer),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () =>
                    context.openInApp(Routes.newShot(beanId, from: shot.id)),
                icon: const Icon(Icons.replay),
                label: Text(l10n.referenceRepeat),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A dica de como marcar a referência, num grão com extrações e sem
/// referência.
class ReferenceHint extends StatelessWidget {
  const ReferenceHint({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.star_border,
              size: 20,
              color: AppColors.of(context).highlight,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.l10n.referenceHint,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
