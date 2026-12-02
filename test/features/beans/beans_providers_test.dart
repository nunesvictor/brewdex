import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';

void main() {
  test('cria, edita, arquiva e desarquiva, gravando cada mudança', () async {
    final store = MemoryLocalStore();
    final container = createContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        newIdProvider.overrideWithValue(() => 'b1'),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 28, 9)),
      ],
    );
    final actions = container.read(beanActionsProvider);
    await container.read(brewDataProvider.future);

    final id = await actions.create(
      const BeanDraft(roaster: ' Torrefação ', name: 'Mantiqueira'),
    );
    expect(id, 'b1');
    final created = savedData(store).beans.single;
    expect(created.roaster, 'Torrefação');
    expect(created.createdAt, DateTime.utc(2026, 11, 28, 9));

    await actions.update(
      'b1',
      const BeanDraft(roaster: 'Torrefação', name: 'Mantiqueira', origin: 'MG'),
    );
    expect(savedData(store).beans.single.origin, 'MG');

    await actions.setArchived('b1', archived: true);
    expect(savedData(store).beans.single.archived, isTrue);
    await actions.setArchived('b1', archived: false);
    expect(savedData(store).beans.single.archived, isFalse);
  });

  test('marca e tira a referência', () async {
    final store = storeWith(shotsData());
    final container = createContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final actions = container.read(beanActionsProvider);
    await container.read(brewDataProvider.future);

    await actions.markReference('b1', BrewMethod.espresso, 's1');
    expect(beanById(savedData(store), 'b1')!.references, {
      BrewMethod.espresso: 's1',
    });
    await actions.markReference('b1', BrewMethod.espresso, null);
    expect(beanById(savedData(store), 'b1')!.references, isEmpty);
  });
}
