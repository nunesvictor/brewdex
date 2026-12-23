import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:material_ui/material_ui.dart';

/// O selo de frescor do grão (#31), no cartão e no detalhe. Com o tema da
/// cafeteria (#140), tem cara de carimbo: caixa alta, letras espaçadas e
/// contorno na cor dos rótulos enquanto descansa, no auge ou recém-aberto;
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
      Freshness.resting => (l10n.freshResting, null, colors.label),
      Freshness.peak => (l10n.freshPeak, null, colors.label),
      Freshness.openedRecently => (
        l10n.freshOpenedRecently,
        null,
        colors.label,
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
        // Sem fundo, o carimbo: só o contorno.
        border: background == null
            ? Border.all(color: foreground, width: 1.5)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
