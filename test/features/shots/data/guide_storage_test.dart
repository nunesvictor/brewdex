import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/helpers.dart';

void main() {
  test('lê os nomes; um método desconhecido fica de fora', () {
    expect(parseGuides(null), isEmpty);
    expect(parseGuides(['pourOver', 'aeropress']), {BrewMethod.pourOver});
  });

  test('o shared_preferences guarda a escolha numa chave própria', () async {
    SharedPreferences.setMockInitialValues({});
    const storage = PrefsGuideStorage();

    expect(await storage.read(), isEmpty);
    await storage.write({BrewMethod.espresso});
    expect(await storage.read(), {BrewMethod.espresso});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(PrefsGuideStorage.key), ['espresso']);
  });

  test('o padrão é o shared_preferences', () {
    expect(
      createContainer().read(guideStorageProvider),
      isA<PrefsGuideStorage>(),
    );
  });

  test('começa na escolha lida, liga e desliga', () async {
    final storage = MemoryGuideStorage({BrewMethod.pourOver});
    final container = createContainer(
      overrides: [
        guideStorageProvider.overrideWithValue(storage),
        initialGuidesProvider.overrideWithValue({BrewMethod.pourOver}),
      ],
    );
    final guides = container.read(guidesProvider.notifier);

    expect(container.read(guidesProvider), {BrewMethod.pourOver});
    await guides.set(BrewMethod.espresso, on: true);
    expect(await storage.read(), {BrewMethod.pourOver, BrewMethod.espresso});
    await guides.set(BrewMethod.pourOver, on: false);
    expect(container.read(guidesProvider), {BrewMethod.espresso});
    expect(await storage.read(), {BrewMethod.espresso});
  });
}
