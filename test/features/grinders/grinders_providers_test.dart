import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/grinders/grinders_providers.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';

void main() {
  test('cria, renomeia e apaga, gravando cada mudança', () async {
    final store = MemoryLocalStore();
    final container = createContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        newIdProvider.overrideWithValue(() => 'g1'),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 28, 9)),
      ],
    );
    final actions = container.read(grinderActionsProvider);
    await container.read(brewDataProvider.future);

    await actions.create('  Kingrinder K6 ');
    expect(savedData(store).grinders, [
      Grinder(
        id: 'g1',
        name: 'Kingrinder K6',
        createdAt: DateTime.utc(2026, 11, 28, 9),
      ),
    ]);

    await actions.rename('g1', 'K6');
    expect(savedData(store).grinders.single.name, 'K6');

    await actions.delete('g1');
    expect(savedData(store).grinders, isEmpty);
  });

  test('apagar um moedor em uso falha e não grava', () async {
    final store = storeWith(grinderData());
    final container = createContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    await container.read(brewDataProvider.future);

    await expectLater(
      container.read(grinderActionsProvider).delete('g1'),
      throwsA(isA<GrinderInUse>()),
    );
    expect(store.writes, 0);
  });
}
