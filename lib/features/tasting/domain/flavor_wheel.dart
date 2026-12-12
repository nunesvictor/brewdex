/// A roda de sabores do BrewDex (#75): dois níveis, grupo → sabor.
///
/// A roda oficial (SCA / World Coffee Research) tem direitos autorais; esta
/// é uma lista própria, com os grupos que são vocabulário comum na
/// degustação de café. Os ids são estáveis (é o que vai para os dados); os
/// nomes ficam nos ARBs (`flavor_text.dart`). A ordem é a da tela: as notas
/// novas (#117) entram junto das parecidas, sem mudar os ids das outras.
enum FlavorGroup {
  fruity,
  floral,
  sweet,
  chocolate,
  nutty,
  spices,
  roasted,
  fermented,
  vegetal,
  defects,
}

enum Flavor {
  berry(FlavorGroup.fruity),
  citrus(FlavorGroup.fruity),
  stoneFruit(FlavorGroup.fruity),
  yellowFruit(FlavorGroup.fruity),
  tropical(FlavorGroup.fruity),
  driedFruit(FlavorGroup.fruity),
  flowers(FlavorGroup.floral),
  tea(FlavorGroup.floral),
  caramel(FlavorGroup.sweet),
  brownSugar(FlavorGroup.sweet),
  molasses(FlavorGroup.sweet),
  honey(FlavorGroup.sweet),
  vanilla(FlavorGroup.sweet),
  milkChocolate(FlavorGroup.chocolate),
  darkChocolate(FlavorGroup.chocolate),
  cocoa(FlavorGroup.chocolate),
  nuts(FlavorGroup.nutty),
  hazelnut(FlavorGroup.nutty),
  walnut(FlavorGroup.nutty),
  almond(FlavorGroup.nutty),
  peanut(FlavorGroup.nutty),
  cinnamon(FlavorGroup.spices),
  clove(FlavorGroup.spices),
  pepper(FlavorGroup.spices),
  cereal(FlavorGroup.roasted),
  malt(FlavorGroup.roasted),
  toast(FlavorGroup.roasted),
  smoky(FlavorGroup.roasted),
  wine(FlavorGroup.fermented),
  fermented(FlavorGroup.fermented),
  sour(FlavorGroup.fermented),
  herbal(FlavorGroup.vegetal),
  green(FlavorGroup.vegetal),
  papery(FlavorGroup.defects),
  earthy(FlavorGroup.defects),
  rubber(FlavorGroup.defects);

  Flavor(this.group);

  final FlavorGroup group;

  /// Os sabores do [group], na ordem da roda.
  static List<Flavor> of(FlavorGroup group) => [
    for (final flavor in values)
      if (flavor.group == group) flavor,
  ];

  /// Os ids salvos de volta em sabores, na ordem da roda, sem repetir. Um id
  /// que este app não conhece (de uma versão mais nova) fica de fora.
  static List<Flavor> fromIds(Iterable<String> ids) {
    final known = ids.toSet();
    return [
      for (final flavor in values)
        if (known.contains(flavor.name)) flavor,
    ];
  }
}

/// Pouco, médio ou muito: acidez, doçura, amargor e corpo (#75).
enum TasteLevel { low, medium, high }
