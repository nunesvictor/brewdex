import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O nome do grupo da roda de sabores (#75).
String flavorGroupLabel(AppLocalizations l10n, FlavorGroup group) =>
    switch (group) {
      FlavorGroup.fruity => l10n.flavorGroupFruity,
      FlavorGroup.floral => l10n.flavorGroupFloral,
      FlavorGroup.sweet => l10n.flavorGroupSweet,
      FlavorGroup.chocolate => l10n.flavorGroupChocolate,
      FlavorGroup.nutty => l10n.flavorGroupNutty,
      FlavorGroup.spices => l10n.flavorGroupSpices,
      FlavorGroup.roasted => l10n.flavorGroupRoasted,
      FlavorGroup.fermented => l10n.flavorGroupFermented,
      FlavorGroup.vegetal => l10n.flavorGroupVegetal,
      FlavorGroup.defects => l10n.flavorGroupDefects,
    };

/// O nome do sabor (#75).
String flavorLabel(AppLocalizations l10n, Flavor flavor) => switch (flavor) {
  Flavor.berry => l10n.flavorBerry,
  Flavor.citrus => l10n.flavorCitrus,
  Flavor.stoneFruit => l10n.flavorStoneFruit,
  Flavor.yellowFruit => l10n.flavorYellowFruit,
  Flavor.tropical => l10n.flavorTropical,
  Flavor.driedFruit => l10n.flavorDriedFruit,
  Flavor.flowers => l10n.flavorFlowers,
  Flavor.tea => l10n.flavorTea,
  Flavor.caramel => l10n.flavorCaramel,
  Flavor.brownSugar => l10n.flavorBrownSugar,
  Flavor.molasses => l10n.flavorMolasses,
  Flavor.honey => l10n.flavorHoney,
  Flavor.vanilla => l10n.flavorVanilla,
  Flavor.milkChocolate => l10n.flavorMilkChocolate,
  Flavor.darkChocolate => l10n.flavorDarkChocolate,
  Flavor.cocoa => l10n.flavorCocoa,
  Flavor.nuts => l10n.flavorNuts,
  Flavor.hazelnut => l10n.flavorHazelnut,
  Flavor.walnut => l10n.flavorWalnut,
  Flavor.almond => l10n.flavorAlmond,
  Flavor.peanut => l10n.flavorPeanut,
  Flavor.cinnamon => l10n.flavorCinnamon,
  Flavor.clove => l10n.flavorClove,
  Flavor.pepper => l10n.flavorPepper,
  Flavor.cereal => l10n.flavorCereal,
  Flavor.malt => l10n.flavorMalt,
  Flavor.toast => l10n.flavorToast,
  Flavor.smoky => l10n.flavorSmoky,
  Flavor.wine => l10n.flavorWine,
  Flavor.fermented => l10n.flavorFermented,
  Flavor.sour => l10n.flavorSour,
  Flavor.herbal => l10n.flavorHerbal,
  Flavor.green => l10n.flavorGreen,
  Flavor.papery => l10n.flavorPapery,
  Flavor.earthy => l10n.flavorEarthy,
  Flavor.rubber => l10n.flavorRubber,
};

/// Os quatro atributos da degustação (#76).
enum TasteAttribute { acidity, sweetness, bitterness, body }

/// O nome do atributo: "Acidez".
String tasteAttributeLabel(AppLocalizations l10n, TasteAttribute attribute) =>
    switch (attribute) {
      TasteAttribute.acidity => l10n.tasteAcidity,
      TasteAttribute.sweetness => l10n.tasteSweetness,
      TasteAttribute.bitterness => l10n.tasteBitterness,
      TasteAttribute.body => l10n.tasteBody,
    };

/// O nível no botão, concordando com o atributo: "Pouca" acidez, "Pouco"
/// amargor, corpo "Leve".
String tasteLevelLabel(
  AppLocalizations l10n,
  TasteAttribute attribute,
  TasteLevel level,
) => switch ((attribute, level)) {
  (TasteAttribute.body, TasteLevel.low) => l10n.tasteBodyLight,
  (TasteAttribute.body, TasteLevel.medium) => l10n.tasteBodyMedium,
  (TasteAttribute.body, TasteLevel.high) => l10n.tasteBodyFull,
  (TasteAttribute.bitterness, TasteLevel.low) => l10n.tasteLevelLowMasc,
  (TasteAttribute.bitterness, TasteLevel.medium) => l10n.tasteLevelMediumMasc,
  (TasteAttribute.bitterness, TasteLevel.high) => l10n.tasteLevelHighMasc,
  (_, TasteLevel.low) => l10n.tasteLevelLow,
  (_, TasteLevel.medium) => l10n.tasteLevelMedium,
  (_, TasteLevel.high) => l10n.tasteLevelHigh,
};

/// O atributo e o nível numa expressão: "Muita acidez", "Corpo médio".
String tastePhrase(
  AppLocalizations l10n,
  TasteAttribute attribute,
  TasteLevel level,
) => switch ((attribute, level)) {
  (TasteAttribute.acidity, TasteLevel.low) => l10n.acidityLow,
  (TasteAttribute.acidity, TasteLevel.medium) => l10n.acidityMedium,
  (TasteAttribute.acidity, TasteLevel.high) => l10n.acidityHigh,
  (TasteAttribute.sweetness, TasteLevel.low) => l10n.sweetnessLow,
  (TasteAttribute.sweetness, TasteLevel.medium) => l10n.sweetnessMedium,
  (TasteAttribute.sweetness, TasteLevel.high) => l10n.sweetnessHigh,
  (TasteAttribute.bitterness, TasteLevel.low) => l10n.bitternessLow,
  (TasteAttribute.bitterness, TasteLevel.medium) => l10n.bitternessMedium,
  (TasteAttribute.bitterness, TasteLevel.high) => l10n.bitternessHigh,
  (TasteAttribute.body, TasteLevel.low) => l10n.bodyLow,
  (TasteAttribute.body, TasteLevel.medium) => l10n.bodyMedium,
  (TasteAttribute.body, TasteLevel.high) => l10n.bodyHigh,
};

/// Os sabores salvos numa linha, na ordem da roda: "Cítrico · Cacau".
/// Vazio sem sabores (os desconhecidos ficam de fora).
String flavorsLine(AppLocalizations l10n, List<String> ids) =>
    Flavor.fromIds(ids).map((f) => flavorLabel(l10n, f)).join(' · ');

/// Os atributos marcados da extração numa linha: "Muita acidez · Corpo
/// médio". Vazio sem nenhum. Com [notableOnly], só os que fogem do médio,
/// como no cartão (#87): "Pouca doçura".
String tasteLine(
  AppLocalizations l10n,
  Shot shot, {
  bool notableOnly = false,
}) => [
  for (final (attribute, level) in [
    (TasteAttribute.acidity, shot.acidity),
    (TasteAttribute.sweetness, shot.sweetness),
    (TasteAttribute.bitterness, shot.bitterness),
    (TasteAttribute.body, shot.body),
  ])
    if (level != null && !(notableOnly && level == TasteLevel.medium))
      tastePhrase(l10n, attribute, level),
].join(' · ');
