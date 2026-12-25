import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/stamp.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:intl/intl.dart';

/// Gramas com uma casa decimal, no formato do idioma (18,5 em pt).
String formatGrams(AppLocalizations l10n, double grams) =>
    NumberFormat('0.0', l10n.localeName).format(grams);

/// A proporção como "1:2,0".
String formatRatio(AppLocalizations l10n, double ratio) =>
    '1:${NumberFormat('0.0', l10n.localeName).format(ratio)}';

/// Uma faixa de proporção (#131): "1:1–1:1,5", "1:1,8–1:2,5".
String formatRatioRange(
  AppLocalizations l10n,
  ({double min, double max}) range,
) {
  final format = NumberFormat('0.#', l10n.localeName);
  return '1:${format.format(range.min)}–1:${format.format(range.max)}';
}

/// O nome do estilo do espresso (#131).
String styleLabel(AppLocalizations l10n, EspressoStyle style) =>
    switch (style) {
      EspressoStyle.ristretto => l10n.styleRistretto,
      EspressoStyle.normal => l10n.styleNormal,
      EspressoStyle.lungo => l10n.styleLungo,
    };

/// Quando foi a extração: "hoje, 9:05", "ontem, 9:10" ou "25/11, 8:40" (na
/// hora do aparelho).
String shotWhen(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final time = DateFormat.Hm(l10n.localeName).format(local);
  final day = DateTime(local.year, local.month, local.day);
  final days = DateTime(now.year, now.month, now.day).difference(day).inDays;
  return switch (days) {
    0 => l10n.shotToday(time),
    1 => l10n.shotYesterday(time),
    _ => l10n.shotOnDay(DateFormat.Md(l10n.localeName).format(local), time),
  };
}

/// Gramas sem o ",0" quando é redondo (18 g, 18,5 g): para o resumo da
/// receita de referência.
String formatGramsShort(AppLocalizations l10n, double grams) =>
    NumberFormat('0.#', l10n.localeName).format(grams);

/// O tamanho do filtro: "1 xícara", "2 xícaras" (#33).
String basketSizeLabel(AppLocalizations l10n, BasketSize size) =>
    switch (size) {
      BasketSize.oneCup => l10n.basketOneCup,
      BasketSize.twoCups => l10n.basketTwoCups,
    };

/// A parede do filtro, para os botões: "Parede simples".
String basketWallLabel(AppLocalizations l10n, BasketWall wall) =>
    switch (wall) {
      BasketWall.singleWall => l10n.basketSingleWall,
      BasketWall.doubleWall => l10n.basketDoubleWall,
    };

/// A parede do filtro no meio de uma frase: "parede simples".
String basketWallShort(AppLocalizations l10n, BasketWall wall) =>
    switch (wall) {
      BasketWall.singleWall => l10n.basketSingleWallShort,
      BasketWall.doubleWall => l10n.basketDoubleWallShort,
    };

/// Como a extração foi feita, na linha embaixo da receita: moedor e
/// regulagem, e o filtro ("Oster Xpert na 12 · 1 xícara, parede simples").
/// `null` quando nada disso foi registrado.
String? shotSetup(AppLocalizations l10n, BrewData data, Shot shot) {
  final grind = switch ((
    grinderById(data, shot.grinderId),
    shot.grindSetting,
  )) {
    (final g?, final s?) => l10n.shotGrinderAt(g.name, s),
    (final g?, null) => g.name,
    (null, final s?) => l10n.shotGrindOnly(s),
    (null, null) => null,
  };
  final basket = [
    if (shot.basketSize case final size?) basketSizeLabel(l10n, size),
    if (shot.basketWall case final wall?) basketWallShort(l10n, wall),
  ].join(', ');
  final parts = [?grind, if (basket.isNotEmpty) basket];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// O que mudou no preparo de [shot] em relação a [base] (#87), na linha do
/// cartão: "Regulagem 13 · Parede dupla". `null` quando nada mudou. Só
/// entra o que [shot] registrou (um campo deixado vazio não é mudança).
String? shotSetupChanges(
  AppLocalizations l10n,
  BrewData data,
  Shot shot,
  Shot base,
) {
  final parts = [
    if (shot.grinderId != base.grinderId)
      grinderById(data, shot.grinderId)?.name ?? l10n.shotGrinderNone,
    if (shot.grindSetting case final grind? when grind != base.grindSetting)
      l10n.shotGrindOnly(grind),
    if (shot.basketSize case final size? when size != base.basketSize)
      basketSizeLabel(l10n, size),
    if (shot.basketWall case final wall? when wall != base.basketWall)
      basketWallLabel(l10n, wall),
    if (shot.temperatureC case final t? when t != base.temperatureC) '$t °C',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// O nome do método: "Espresso", "Coado" (#63).
String methodLabel(AppLocalizations l10n, BrewMethod method) =>
    switch (method) {
      BrewMethod.espresso => l10n.methodEspresso,
      BrewMethod.pourOver => l10n.methodPourOver,
      BrewMethod.frenchPress => l10n.methodFrenchPress,
    };

/// A ilustração do método (#141).
CoffeeArt methodArt(BrewMethod method) => switch (method) {
  BrewMethod.espresso => CoffeeArt.espresso,
  BrewMethod.pourOver => CoffeeArt.pourOver,
  BrewMethod.frenchPress => CoffeeArt.frenchPress,
};

/// Segundos como m:ss ("3:45"), o tempo do coado e da prensa.
String formatMinSec(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Lê o tempo do coado: "3:45", ou só os minutos ("4"). Vazio é `null`
/// (opcional); inválido é 0, que a validação recusa.
int? parseMinSec(String text) {
  final clean = text.trim();
  if (clean.isEmpty) return null;
  final match = RegExp(r'^(\d{1,3})(?::([0-5]\d))?$').firstMatch(clean);
  if (match == null) return 0;
  return int.parse(match[1]!) * 60 + int.parse(match[2] ?? '0');
}

/// A receita da extração na lista: "18,0 g → 36,0 g · 28 s" no espresso;
/// "30 g → 480 g · 3:45" no coado e na prensa (o tempo, se houver).
String shotRecipeText(AppLocalizations l10n, Shot shot) =>
    switch ((shot.method, shot.timeSeconds)) {
      (BrewMethod.espresso, final seconds) => l10n.shotRecipe(
        formatGrams(l10n, shot.doseGrams),
        formatGrams(l10n, shot.yieldGrams),
        seconds ?? 0,
      ),
      (_, final seconds?) => l10n.pourOverRecipeTime(
        formatGramsShort(l10n, shot.doseGrams),
        formatGramsShort(l10n, shot.yieldGrams),
        formatMinSec(seconds),
      ),
      (_, null) => l10n.pourOverRecipe(
        formatGramsShort(l10n, shot.doseGrams),
        formatGramsShort(l10n, shot.yieldGrams),
      ),
    };

/// O nome da bebida, com leite (#94) ou com água (#132).
String drinkLabel(AppLocalizations l10n, Drink drink) => switch (drink) {
  Drink.macchiato => l10n.drinkMacchiato,
  Drink.cortado => l10n.drinkCortado,
  Drink.flatWhite => l10n.drinkFlatWhite,
  Drink.cappuccino => l10n.drinkCappuccino,
  Drink.latte => l10n.drinkLatte,
  Drink.americano => l10n.drinkAmericano,
  Drink.longBlack => l10n.drinkLongBlack,
  Drink.icedAmericano => l10n.drinkIcedAmericano,
  Drink.espressoTonic => l10n.drinkEspressoTonic,
  Drink.other => l10n.drinkOther,
};

/// O rótulo da água da bebida com água (#132): "Tônica" no espresso
/// tônica, "Água" nas outras.
String waterLabel(AppLocalizations l10n, Drink drink) =>
    drink == Drink.espressoTonic ? l10n.shotTonicLabel : l10n.shotWaterLabel;

/// A espuma: fina, cremosa ou alta (#94).
String foamLabel(AppLocalizations l10n, Foam foam) => switch (foam) {
  Foam.thin => l10n.foamThin,
  Foam.creamy => l10n.foamCreamy,
  Foam.thick => l10n.foamThick,
};

/// A unidade do leite: "ml" ou "g".
String milkUnitLabel(AppLocalizations l10n, MilkUnit unit) => switch (unit) {
  MilkUnit.ml => 'ml',
  MilkUnit.g => l10n.unitGrams,
};

/// A quantidade de leite: "125 g", "120 ml".
String formatMilk(AppLocalizations l10n, double amount, MilkUnit? unit) =>
    '${formatGramsShort(l10n, amount)} '
    '${milkUnitLabel(l10n, unit ?? MilkUnit.ml)}';

/// A dica curta da bebida (#94): "uns 105–155 g de leite, espuma alta…",
/// com o leite na [unit] escolhida; nas com água, a água em ml (#132).
/// `null` em "Outra".
String? drinkHint(AppLocalizations l10n, Drink drink, MilkUnit unit) {
  final hint = switch (drink) {
    Drink.macchiato => l10n.drinkHintMacchiato,
    Drink.cortado => l10n.drinkHintCortado,
    Drink.flatWhite => l10n.drinkHintFlatWhite,
    Drink.cappuccino => l10n.drinkHintCappuccino,
    Drink.latte => l10n.drinkHintLatte,
    Drink.americano => l10n.drinkHintAmericano,
    Drink.longBlack => l10n.drinkHintLongBlack,
    Drink.icedAmericano => l10n.drinkHintIcedAmericano,
    Drink.espressoTonic => l10n.drinkHintEspressoTonic,
    Drink.other => null,
  };
  final range = isWaterDrink(drink)
      ? waterRangeMl(drink)
      : milkRange(drink, unit);
  if (hint == null || range == null) return null;
  final shown = isWaterDrink(drink) ? 'ml' : milkUnitLabel(l10n, unit);
  return hint('${range.min}–${range.max} $shown');
}

/// A marca da bebida no cartão (#94): "Cappuccino · 125 g", "Americano ·
/// 120 ml" (#132), ou só o nome sem a quantidade. `null` no espresso puro.
String? drinkTag(AppLocalizations l10n, Shot shot) {
  final drink = shot.drink;
  if (drink == null) return null;
  return [
    drinkLabel(l10n, drink),
    if (shot.milkAmount case final amount?)
      formatMilk(l10n, amount, shot.milkUnit),
    if (shot.waterMl case final water?) '$water ml',
  ].join(' · ');
}

/// Um alvo de tempo em segundos: "25–32" (#142).
String formatSecondsRange(({int min, int max}) range) =>
    '${range.min}–${range.max}';

/// O carimbo de uma extração (#143, #144), já com a cor: no alvo no tom de
/// carimbo, o resto como aviso.
/// [size] é o diâmetro: 70 no detalhe, pequeno no cartão da lista (#147).
Stamp stampFor(AppLocalizations l10n, ShotStamp stamp, {double size = 70}) =>
    Stamp(
      switch (stamp) {
        ShotStamp.onTarget => l10n.stampOnTarget,
        ShotStamp.fast => l10n.stampFast,
        ShotStamp.slow => l10n.stampSlow,
        ShotStamp.short => l10n.stampShort,
        ShotStamp.long => l10n.stampLong,
      },
      warning: stamp != ShotStamp.onTarget,
      size: size,
    );
