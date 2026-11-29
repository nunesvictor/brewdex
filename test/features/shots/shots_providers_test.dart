import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';

void main() {
  test('cria, edita e apaga, gravando cada mudança', () async {
    final store = storeWith(shotsData());
    final container = createContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        newIdProvider.overrideWithValue(() => 'novo'),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 28, 11)),
      ],
    );
    final actions = container.read(shotActionsProvider);
    await container.read(brewDataProvider.future);

    await actions.create(
      'b2',
      const ShotDraft(
        doseGrams: 18,
        yieldGrams: 36,
        timeSeconds: 28,
        grinderId: 'g1',
      ),
    );
    final created = shotById(savedData(store), 'novo')!;
    expect(created.beanId, 'b2');
    expect(created.createdAt, DateTime.utc(2026, 11, 28, 11));

    await actions.update(
      'novo',
      const ShotDraft(doseGrams: 18.4, yieldGrams: 36, timeSeconds: 28),
    );
    expect(shotById(savedData(store), 'novo')!.doseGrams, 18.4);

    await actions.delete('novo');
    expect(shotById(savedData(store), 'novo'), isNull);
  });
}
