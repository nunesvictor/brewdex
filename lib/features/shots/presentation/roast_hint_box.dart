import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/shots/domain/roast_hint.dart';
import 'package:material_ui/material_ui.dart';

/// A comparação com o outro grão (#104): "Comece um pouco mais fino que no
/// Catucaí (torra média), no Oster Xpert.". `null` sem grão para comparar.
String? roastCompareText(
  AppLocalizations l10n,
  RoastHint hint,
  String grinder,
) {
  final base = hint.base;
  if (base == null) return null;
  if (hint.steps == 0) return l10n.roastHintSame(beanTitle(base), grinder);
  // Mais escuro (passos positivos) pede moagem mais grossa. Nunca "muito".
  final direction = switch (hint.steps) {
    1 => l10n.roastSlightlyCoarser,
    -1 => l10n.roastSlightlyFiner,
    > 1 => l10n.roastCoarser,
    _ => l10n.roastFiner,
  };
  return l10n.roastHintCompare(
    direction,
    beanTitle(base),
    base.roastLevel!.label(l10n).toLowerCase(),
    grinder,
  );
}

/// A linha geral da torra: temperatura, proporção e, sem pó de pacote, a
/// moagem.
String roastGeneralText(
  AppLocalizations l10n,
  RoastLevel level, {
  required bool ground,
}) {
  final name = level.label(l10n).toLowerCase();
  return switch ((level, ground)) {
    (RoastLevel.light || RoastLevel.mediumLight, false) =>
      l10n.roastGeneralLight(name),
    (RoastLevel.light || RoastLevel.mediumLight, true) =>
      l10n.roastGeneralLightGround(name),
    (RoastLevel.medium, _) => l10n.roastGeneralMedium(name),
    (_, false) => l10n.roastGeneralDark(name),
    (_, true) => l10n.roastGeneralDarkGround(name),
  };
}

/// O aviso do primeiro espresso pela torra (#104), no lugar do "preenchida
/// com a última". Não preenche nenhum campo.
class RoastHintBox extends StatelessWidget {
  const RoastHintBox({
    required this.bean,
    required this.hint,
    required this.grinder,
    super.key,
  });

  final Bean bean;
  final RoastHint hint;

  /// O nome do moedor escolhido, para a comparação.
  final String grinder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final style = TextStyle(fontSize: 13, color: colors.onHighlightContainer);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.highlightContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              l10n.roastHintTitle(
                beanTitle(bean),
                hint.level.label(l10n).toLowerCase(),
              ),
              style: style.copyWith(fontWeight: FontWeight.w600),
            ),
            if (roastCompareText(l10n, hint, grinder) case final text?)
              Text(text, style: style),
            Text(
              roastGeneralText(l10n, hint.level, ground: bean.ground),
              style: style,
            ),
          ],
        ),
      ),
    );
  }
}
