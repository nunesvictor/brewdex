import 'package:brewdex/core/l10n/l10n.dart';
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
  Flavor.tropical => l10n.flavorTropical,
  Flavor.driedFruit => l10n.flavorDriedFruit,
  Flavor.flowers => l10n.flavorFlowers,
  Flavor.tea => l10n.flavorTea,
  Flavor.caramel => l10n.flavorCaramel,
  Flavor.brownSugar => l10n.flavorBrownSugar,
  Flavor.honey => l10n.flavorHoney,
  Flavor.vanilla => l10n.flavorVanilla,
  Flavor.milkChocolate => l10n.flavorMilkChocolate,
  Flavor.darkChocolate => l10n.flavorDarkChocolate,
  Flavor.cocoa => l10n.flavorCocoa,
  Flavor.nuts => l10n.flavorNuts,
  Flavor.almond => l10n.flavorAlmond,
  Flavor.peanut => l10n.flavorPeanut,
  Flavor.cinnamon => l10n.flavorCinnamon,
  Flavor.clove => l10n.flavorClove,
  Flavor.pepper => l10n.flavorPepper,
  Flavor.cereal => l10n.flavorCereal,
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
