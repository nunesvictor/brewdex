import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:material_ui/material_ui.dart';

/// O texto da dica (#78). No espresso, a moagem vem com o alvo de tempo.
String dialInText(
  AppLocalizations l10n,
  DialInAdvice advice,
  BrewMethod method,
) => switch ((advice.tip, method)) {
  (DialInTip.grindFiner, BrewMethod.espresso) => l10n.dialInGrindFinerEspresso,
  (DialInTip.grindCoarser, BrewMethod.espresso) =>
    l10n.dialInGrindCoarserEspresso,
  (DialInTip.grindFiner, _) => l10n.dialInGrindFiner,
  (DialInTip.grindCoarser, _) => l10n.dialInGrindCoarser,
  (DialInTip.moreYield, _) => l10n.dialInMoreYield,
  (DialInTip.lessYield, _) => l10n.dialInLessYield,
  (DialInTip.hotterOrMoreCoffee, _) => l10n.dialInHotterOrMoreCoffee,
  (DialInTip.moreWater, _) => l10n.dialInMoreWater,
  (DialInTip.moreDose, _) => l10n.dialInMoreDose,
  (DialInTip.lessDose, _) => l10n.dialInLessDose,
};

/// A dica para a próxima extração (#78), já calculada (`dialInAdvice`).
class DialInTipBox extends StatelessWidget {
  const DialInTipBox({required this.advice, required this.method, super.key});

  final DialInAdvice advice;
  final BrewMethod method;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Semantics(
      label: l10n.dialInLabel,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.highlightContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline, size: 18, color: colors.highlight),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dialInText(l10n, advice, method),
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.onHighlightContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
