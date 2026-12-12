import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/helpers.dart';

void main() {
  test('10 grupos, 36 sabores, todo grupo com sabores', () {
    expect(FlavorGroup.values, hasLength(10));
    expect(Flavor.values, hasLength(36));
    for (final group in FlavorGroup.values) {
      expect(Flavor.of(group), isNotEmpty, reason: group.name);
    }
    expect(Flavor.of(FlavorGroup.chocolate), [
      Flavor.milkChocolate,
      Flavor.darkChocolate,
      Flavor.cocoa,
    ]);
  });

  test(
    'dos ids salvos: na ordem da roda, sem repetir, sem os desconhecidos',
    () {
      expect(Flavor.fromIds(['cocoa', 'berry', 'cocoa', 'durian']), [
        Flavor.berry,
        Flavor.cocoa,
      ]);
      expect(Flavor.fromIds(const []), isEmpty);
    },
  );

  test('todo grupo e todo sabor tem nome nos dois idiomas', () {
    for (final l10n in [ptText, enText]) {
      final groups = {
        for (final g in FlavorGroup.values) flavorGroupLabel(l10n, g),
      };
      expect(groups, hasLength(FlavorGroup.values.length));
      for (final flavor in Flavor.values) {
        expect(flavorLabel(l10n, flavor), isNotEmpty);
      }
    }
    expect(flavorLabel(ptText, Flavor.brownSugar), 'Rapadura');
    expect(flavorLabel(enText, Flavor.berry), 'Berries');
    expect(flavorGroupLabel(ptText, FlavorGroup.nutty), 'Castanhas');
  });

  test('as notas novas (#117), junto das parecidas', () {
    expect(Flavor.of(FlavorGroup.nutty), [
      Flavor.nuts,
      Flavor.hazelnut,
      Flavor.walnut,
      Flavor.almond,
      Flavor.peanut,
    ]);
    expect(
      [
        for (final f in [
          Flavor.hazelnut,
          Flavor.walnut,
          Flavor.molasses,
          Flavor.yellowFruit,
          Flavor.malt,
        ])
          flavorLabel(ptText, f),
      ],
      ['Avelã', 'Nozes', 'Melaço', 'Frutas amarelas', 'Malte'],
    );
    expect(flavorLabel(enText, Flavor.hazelnut), 'Hazelnut');
    // Os ids que vão para os dados.
    expect(Flavor.fromIds(['hazelnut', 'malt']), [
      Flavor.hazelnut,
      Flavor.malt,
    ]);
  });
}
