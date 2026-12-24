import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_title.dart';
import 'package:brewdex/features/beans/presentation/freshness_dot.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:material_ui/material_ui.dart';

/// Um fato da linha do rótulo: o texto, a parte dele em negrito e se é a
/// idade do grão, que leva o ponto do frescor na frente (v1.0.1).
typedef LabelFact = ({String text, String bold, bool age});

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
  LabelFact days(int count, String text) =>
      (text: text, bold: '$count', age: true);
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
          age: false,
        ),
    ];
  }
  return [
    if (bean.process case final process?)
      (text: process.label(l10n), bold: process.label(l10n), age: false),
    if (bean.roastLevel case final level?)
      (
        text: l10n.beanRoastFact(level.label(l10n).toLowerCase()),
        bold: level.label(l10n).toLowerCase(),
        age: false,
      ),
    if (detail && bean.bagGrams != null)
      (
        text: l10n.labelBag(formatGramsShort(l10n, bean.bagGrams!)),
        bold: formatGramsShort(l10n, bean.bagGrams!),
        age: false,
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
/// fatos. Na v1.0.1, tudo centrado e sem rodapé: o frescor é um ponto antes
/// dos dias e a referência, uma estrela no fim da linha.
class BeanLabel extends StatelessWidget {
  const BeanLabel({
    required this.bean,
    required this.facts,
    this.freshness,
    this.reference = false,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final Bean bean;
  final List<LabelFact> facts;
  final Freshness? freshness;

  /// Se o grão tem uma receita de referência: a estrela no fim da linha.
  final bool reference;

  /// Em tela larga, o grão aberto ao lado.
  final bool selected;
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
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MenuLabel(bean.roaster, textAlign: TextAlign.center),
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
                  if (facts.isNotEmpty || reference) ...[
                    const SizedBox(height: 6),
                    LabelFacts(
                      facts: facts,
                      freshness: freshness,
                      reference: reference,
                      color: muted,
                    ),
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

/// A linha de fatos, numa linha só e com reticências se não couber: assim os
/// cartões têm a mesma altura e o mesmo centro.
class LabelFacts extends StatelessWidget {
  const LabelFacts({
    required this.facts,
    required this.color,
    this.freshness,
    this.reference = false,
    super.key,
  });

  final List<LabelFact> facts;
  final Freshness? freshness;
  final bool reference;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = Theme.of(context).colorScheme.error;
    const gap = WidgetSpan(child: SizedBox(width: 14));
    final spans = <InlineSpan>[];
    // Quando o frescor pede uma ação, a idade vai na frente: se a linha não
    // couber, as reticências cortam a torra, e não a palavra.
    final warning = freshness != null && freshnessWarns(freshness!);
    final ordered = warning
        ? [...facts.where((f) => f.age), ...facts.where((f) => !f.age)]
        : facts;
    for (final fact in ordered) {
      if (spans.isNotEmpty) spans.add(gap);
      final fresh = fact.age ? freshness : null;
      final warns = fresh != null && freshnessWarns(fresh);
      if (fresh != null) {
        spans
          ..add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: FreshnessDot(fresh),
            ),
          )
          ..add(const WidgetSpan(child: SizedBox(width: 5)));
      }
      spans.add(
        _factSpan(
          fact,
          warn: warns ? ' · ${freshnessName(l10n, fresh).toLowerCase()}' : null,
          warnColor: error,
        ),
      );
    }
    if (reference) {
      if (spans.isNotEmpty) spans.add(gap);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Semantics(
            label: l10n.labelHasReference,
            child: ExcludeSemantics(
              child: Text(
                '★',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.of(context).highlight,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, color: color),
    );
  }

  /// Um fato, com a parte que importa em negrito: "Torra **média**". Quando
  /// o frescor pede uma ação, o fato todo em vermelho, com a palavra.
  TextSpan _factSpan(
    LabelFact fact, {
    required String? warn,
    required Color warnColor,
  }) {
    // Sem a parte em negrito no texto (não acontece), o texto todo comum.
    final at = fact.text.indexOf(fact.bold);
    final (before, strong) = at < 0
        ? (fact.text, '')
        : (fact.text.substring(0, at), fact.bold);
    return TextSpan(
      style: warn == null
          ? null
          : TextStyle(color: warnColor, fontWeight: FontWeight.w600),
      children: [
        TextSpan(text: before),
        TextSpan(
          text: strong,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: fact.text.substring(before.length + strong.length)),
        if (warn != null) TextSpan(text: warn),
      ],
    );
  }
}
