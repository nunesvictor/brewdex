import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:material_ui/material_ui.dart';

/// O texto da dica (#78) para [shot]. No espresso, a moagem e a dose vêm
/// com o alvo do estilo (#131): o de tempo, ou o de proporção quando ela
/// já chegou lá.
String dialInText(AppLocalizations l10n, DialInAdvice advice, Shot shot) {
  final style = shot.espressoStyle;
  final time = espressoTargetSeconds(style);
  final seconds = '${time.min}–${time.max} s';
  final ratio = formatRatioRange(l10n, espressoTargetRatio(style));
  final atRatio = switch (advice.reason) {
    DialInReason.sourAtRatio || DialInReason.bitterAtRatio => true,
    _ => false,
  };
  return switch ((advice.tip, shot.method)) {
    (DialInTip.grindFiner, BrewMethod.espresso) =>
      atRatio
          ? l10n.dialInGrindFinerAtRatio(ratio)
          : l10n.dialInGrindFinerEspresso(seconds),
    (DialInTip.grindCoarser, BrewMethod.espresso) =>
      atRatio
          ? l10n.dialInGrindCoarserAtRatio(ratio)
          : l10n.dialInGrindCoarserEspresso(seconds),
    (DialInTip.grindFiner, _) => l10n.dialInGrindFiner,
    (DialInTip.grindCoarser, _) => l10n.dialInGrindCoarser,
    (DialInTip.moreYield, _) => l10n.dialInMoreYield,
    (DialInTip.lessYield, _) => l10n.dialInLessYield,
    (DialInTip.hotterOrMoreCoffee, _) => l10n.dialInHotterOrMoreCoffee,
    (DialInTip.moreWater, _) => l10n.dialInMoreWater,
    (DialInTip.longerSteep, _) => l10n.dialInLongerSteep,
    (DialInTip.shorterSteep, _) => l10n.dialInShorterSteep,
    (DialInTip.moreDose, _) =>
      atRatio
          ? l10n.dialInMoreDoseAtRatio(ratio)
          : l10n.dialInMoreDose(seconds),
    (DialInTip.lessDose, _) =>
      atRatio
          ? l10n.dialInLessDoseAtRatio(ratio)
          : l10n.dialInLessDose(seconds),
  };
}

/// A dica para a próxima extração (#78), já calculada (`dialInAdvice`).
class DialInTipBox extends StatelessWidget {
  const DialInTipBox({required this.advice, required this.shot, super.key});

  final DialInAdvice advice;

  /// A extração da dica: o método e o estilo dizem o alvo.
  final Shot shot;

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
                  dialInText(l10n, advice, shot),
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
