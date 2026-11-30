import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:material_ui/material_ui.dart';

/// O selo de frescor do grão (#31), no cartão e no detalhe. Cada faixa tem
/// um tom: contorno enquanto descansa, marrom claro no auge ou recém-aberto,
/// dourado quando é bom acabar logo e vermelho quando passou do ponto.
class FreshnessChip extends StatelessWidget {
  const FreshnessChip(this.freshness, {super.key});

  final Freshness freshness;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final (label, background, foreground) = switch (freshness) {
      Freshness.resting => (
        l10n.freshResting,
        Colors.transparent,
        scheme.onSurfaceVariant,
      ),
      Freshness.peak => (
        l10n.freshPeak,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      Freshness.openedRecently => (
        l10n.freshOpenedRecently,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      Freshness.finishSoon => (
        l10n.freshFinishSoon,
        colors.highlightContainer,
        colors.onHighlightContainer,
      ),
      Freshness.past => (
        l10n.freshPast,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: freshness == Freshness.resting
            ? Border.all(color: scheme.outline)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
