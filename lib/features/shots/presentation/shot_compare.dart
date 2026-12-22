import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:material_ui/material_ui.dart';

/// Uma linha da comparação (#95): o rótulo e o valor de cada extração.
/// As notas, menores e em cinza embaixo do valor, dizem o que o valor não
/// diz: o tipo do leite (#123).
typedef CompareRow = ({
  String label,
  String a,
  String b,
  String? aNote,
  String? bNote,
});

/// A nota em estrelas de texto ("★★★☆☆"), para caber na tabela.
String starsText(int? rating) =>
    rating == null ? '—' : '★' * rating + '☆' * (5 - rating);

/// As linhas da comparação de [a] com [b] (#95): receita, preparo, bebida e
/// avaliação. Os comentários ficam fora (texto longo). Os campos que não
/// fazem sentido no grão ou no método somem, como no detalhe.
List<CompareRow> compareRows(
  AppLocalizations l10n,
  BrewData data,
  Bean bean,
  Shot a,
  Shot b,
) {
  const none = '—';
  final espresso = a.method == BrewMethod.espresso;
  CompareRow row(
    String label,
    String Function(Shot shot) value, {
    String? Function(Shot shot)? note,
  }) => (
    label: label,
    a: value(a),
    b: value(b),
    aNote: note?.call(a),
    bNote: note?.call(b),
  );
  String grams(double value) => '${formatGrams(l10n, value)} g';
  String basket(Shot s) {
    final text = [
      if (s.basketSize case final size?) basketSizeLabel(l10n, size),
      if (s.basketWall case final wall?) basketWallShort(l10n, wall),
    ].join(', ');
    return text.isEmpty ? none : text;
  }

  String milk(Shot s) {
    final parts = [
      if (s.milkAmount case final amount?) formatMilk(l10n, amount, s.milkUnit),
      ?milkById(data, s.milkId)?.name,
    ];
    return parts.isEmpty ? none : parts.join(' · ');
  }

  bool milkDrink(Shot s) => s.drink != null && !isWaterDrink(s.drink!);
  bool waterDrink(Shot s) => s.drink != null && isWaterDrink(s.drink!);
  final withMilk = milkDrink(a) || milkDrink(b);
  final withWater = waterDrink(a) || waterDrink(b);
  return [
    row(
      espresso ? l10n.shotDoseLabel : l10n.pourOverDoseLabel,
      (s) => grams(s.doseGrams),
    ),
    row(
      espresso ? l10n.shotYieldLabel : l10n.pourOverWaterLabel,
      (s) => grams(s.yieldGrams),
    ),
    row(l10n.shotTimeLabel, (s) {
      final seconds = s.timeSeconds;
      if (seconds == null) return none;
      return espresso ? '$seconds s' : formatMinSec(seconds);
    }),
    row(l10n.shotRatioLabel, (s) => formatRatio(l10n, s.ratio)),
    // O estilo só entra quando uma delas não é a normal (#131).
    if (espresso &&
        (a.espressoStyle != EspressoStyle.normal ||
            b.espressoStyle != EspressoStyle.normal))
      row(l10n.shotStyleLabel, (s) => styleLabel(l10n, s.espressoStyle)),
    // Pó de pacote não tem moedor nem regulagem (#85).
    if (!bean.ground) ...[
      row(
        l10n.shotGrinderLabel,
        (s) => grinderById(data, s.grinderId)?.name ?? none,
      ),
      row(l10n.shotGrindLabel, (s) => s.grindSetting ?? none),
    ],
    if (espresso) row(l10n.shotBasketTitle, basket),
    row(l10n.shotDetailTemperature, (s) {
      final t = s.temperatureC;
      return t == null ? none : '$t °C';
    }),
    if (espresso)
      row(l10n.shotDrinkLabel, (s) {
        final drink = s.drink;
        return drink == null ? l10n.drinkNone : drinkLabel(l10n, drink);
      }),
    if (withMilk) ...[
      row(
        l10n.shotMilkLabel,
        milk,
        note: (s) => switch (milkById(data, s.milkId)) {
          final m? => milkDescription(l10n, m),
          null => null,
        },
      ),
      row(l10n.shotFoamLabel, (s) {
        final foam = s.foam;
        return foam == null ? none : foamLabel(l10n, foam);
      }),
    ],
    // A água das bebidas com água (#132).
    if (withWater)
      row(l10n.shotWaterLabel, (s) {
        final water = s.waterMl;
        return water == null ? none : '$water ml';
      }),
    row(l10n.compareRating, (s) => starsText(s.rating)),
    for (final (attribute, level) in [
      (TasteAttribute.acidity, (Shot s) => s.acidity),
      (TasteAttribute.sweetness, (Shot s) => s.sweetness),
      (TasteAttribute.bitterness, (Shot s) => s.bitterness),
      (TasteAttribute.body, (Shot s) => s.body),
    ])
      row(tasteAttributeLabel(l10n, attribute), (s) {
        final value = level(s);
        return value == null ? none : tasteLevelLabel(l10n, attribute, value);
      }),
    row(l10n.flavorsLabel, (s) {
      final line = flavorsLine(l10n, s.flavors);
      return line.isEmpty ? none : line;
    }),
  ];
}

/// Escolhe a extração para comparar com [shot] (#95): a referência
/// primeiro, depois da mais recente para a mais antiga. Devolve o id, ou
/// `null` se fechou.
Future<String?> pickCompareShot(
  BuildContext context, {
  required BrewData data,
  required Bean bean,
  required Shot shot,
  required DateTime now,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final previous = previousShot(data, shot)?.id;
    final candidates = compareCandidates(data, shot);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
            child: Text(l10n.compareWith, style: theme.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l10n.compareHint, style: muted),
          ),
          for (final other in candidates)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: bean.references[other.method] == other.id
                  ? const Icon(Icons.star)
                  : const Icon(Icons.history),
              title: Text(
                '${shotRecipeText(l10n, other)}  '
                '${formatRatio(l10n, other.ratio)}',
              ),
              subtitle: Text(
                [
                  if (bean.references[other.method] == other.id)
                    l10n.referenceBadge
                  else if (other.id == previous)
                    l10n.comparePrevious,
                  ?drinkTag(l10n, other),
                  if (isTasted(other))
                    starsText(other.rating)
                  else
                    l10n.shotUntasted,
                  shotWhen(l10n, other.createdAt, now),
                ].join(' · '),
              ),
              onTap: () => Navigator.of(context).pop(other.id),
            ),
        ],
      ),
    );
  },
);
