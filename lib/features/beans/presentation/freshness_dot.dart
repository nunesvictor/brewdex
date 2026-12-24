import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:material_ui/material_ui.dart';

/// O nome do estado do frescor, para o leitor de tela e para a palavra que
/// aparece quando o estado pede uma ação.
String freshnessName(AppLocalizations l10n, Freshness freshness) =>
    switch (freshness) {
      Freshness.resting => l10n.freshResting,
      Freshness.peak => l10n.freshPeak,
      Freshness.openedRecently => l10n.freshOpenedRecently,
      Freshness.finishSoon => l10n.freshFinishSoon,
      Freshness.past => l10n.freshPast,
    };

/// Os estados que pedem uma ação: o ponto e a palavra em vermelho.
bool freshnessWarns(Freshness freshness) =>
    freshness == Freshness.finishSoon || freshness == Freshness.past;

/// O ponto do frescor (v1.0.1), antes dos dias na linha de fatos do rótulo.
/// Substitui o selo do canto: contorno enquanto descansa, dourado no auge,
/// neutro quando aberto há pouco e vermelho quando é hora de acabar.
class FreshnessDot extends StatelessWidget {
  const FreshnessDot(this.freshness, {super.key});

  final Freshness freshness;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final muted = scheme.onSurfaceVariant;
    final (fill, border) = switch (freshness) {
      Freshness.resting => (null, Border.all(color: muted, width: 1.5)),
      Freshness.peak => (colors.highlight, null),
      Freshness.openedRecently => (muted, null),
      Freshness.finishSoon || Freshness.past => (scheme.error, null),
    };
    return Semantics(
      label: freshnessName(context.l10n, freshness),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: fill,
          border: border,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
