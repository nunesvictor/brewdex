import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_title.dart';
import 'package:brewdex/features/beans/presentation/freshness_chip.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:material_ui/material_ui.dart';

/// Um fato da linha do rótulo: o texto e a parte dele em negrito.
typedef LabelFact = ({String text, String bold});

/// Os fatos do rótulo (#146): o processo, a torra e a idade. No detalhe
/// ([detail]), o peso do pacote no lugar da idade, que a curva já mostra.
/// No pó, a abertura e quanto resta: é o que importa nele.
List<LabelFact> labelFacts(
  AppLocalizations l10n,
  Bean bean,
  DateTime today, {
  BagLeft? left,
  bool detail = false,
}) {
  LabelFact days(int count, String text) => (text: text, bold: '$count');
  final age = switch ((bean.roastDate, bean.openedDate)) {
    (final roast?, _) when !bean.ground => days(
      daysSince(roast, today),
      l10n.labelDays(daysSince(roast, today)),
    ),
    (_, final opened?) => days(
      daysSince(opened, today),
      l10n.labelOpened(daysSince(opened, today)),
    ),
    _ => null,
  };
  if (bean.ground) {
    return [
      ?age,
      if (left case final left? when !detail)
        (
          text: l10n.labelLeft('${left.leftGrams.round()}'),
          bold: '~${left.leftGrams.round()}',
        ),
    ];
  }
  return [
    if (bean.process case final process?)
      (text: process.label(l10n), bold: process.label(l10n)),
    if (bean.roastLevel case final level?)
      (
        text: l10n.beanRoastFact(level.label(l10n).toLowerCase()),
        bold: level.label(l10n).toLowerCase(),
      ),
    if (detail && bean.bagGrams != null)
      (
        text: l10n.labelBag(formatGramsShort(l10n, bean.bagGrams!)),
        bold: formatGramsShort(l10n, bean.bagGrams!),
      )
    else
      ?age,
  ];
}

/// A linha de baixo do nome: a origem em itálico e, no pó, "moído, 500 g".
String labelSubtitle(AppLocalizations l10n, Bean bean) => [
  ?shownOrigin(bean),
  if (bean.ground)
    [
      l10n.labelGround,
      if (bean.bagGrams case final grams?)
        l10n.labelBag(formatGramsShort(l10n, grams)),
    ].join(', '),
].join(' · ');

/// O grão como o rótulo do pacote (#146): a borda dupla de etiqueta, a
/// torrefação em cima, o nome na serifa, a origem em itálico e a linha de
/// fatos. O carimbo do frescor fica no canto.
class BeanLabel extends StatelessWidget {
  const BeanLabel({
    required this.bean,
    required this.facts,
    this.freshness,
    this.selected = false,
    this.footer = const [],
    this.onTap,
    super.key,
  });

  final Bean bean;
  final List<LabelFact> facts;
  final Freshness? freshness;

  /// Em tela larga, o grão aberto ao lado.
  final bool selected;

  /// Embaixo, depois da régua pontilhada: a referência, na lista.
  final List<Widget> footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final subtitle = labelSubtitle(l10n, bean);
    final chip = freshness == null ? null : FreshnessChip(freshness!);
    return Card(
      margin: EdgeInsets.zero,
      color: selected ? scheme.secondaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          // A borda de dentro: a etiqueta impressa no pacote.
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Center(child: MenuLabel(bean.roaster))),
                      ?chip,
                    ],
                  ),
                  const SizedBox(height: 2),
                  BeanTitleText(
                    bean,
                    textAlign: TextAlign.center,
                    style: AppFonts.numbers(theme.textTheme.headlineSmall),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.numbers(theme.textTheme.bodyLarge)
                          ?.copyWith(
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            color: muted,
                          ),
                    ),
                  if (facts.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 14,
                      runSpacing: 2,
                      children: [
                        for (final fact in facts) _Fact(fact, color: muted),
                      ],
                    ),
                  ],
                  if (footer.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const DottedRule(),
                    const SizedBox(height: 4),
                    ...footer,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Um fato, com a parte que importa em negrito: "Torra **média**".
class _Fact extends StatelessWidget {
  const _Fact(this.fact, {required this.color});

  final LabelFact fact;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Sem a parte em negrito no texto (não acontece), o texto todo comum.
    final at = fact.text.indexOf(fact.bold);
    final (before, strong) = at < 0
        ? (fact.text, '')
        : (fact.text.substring(0, at), fact.bold);
    final style = TextStyle(fontSize: 13, color: color);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: before),
          TextSpan(
            text: strong,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: fact.text.substring(before.length + strong.length)),
        ],
      ),
      style: style,
    );
  }
}
