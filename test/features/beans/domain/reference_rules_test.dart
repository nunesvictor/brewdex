import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  final data = shotsData();
  final mantiqueira = beanById(data, 'b1')!;
  final cerrado = beanById(data, 'b2')!;

  test('a referência do grão', () {
    expect(referenceShot(data, mantiqueira, BrewMethod.espresso)?.id, 's2');
    expect(referenceShot(data, cerrado, BrewMethod.espresso), isNull);
  });

  test('referência que não existe mais, ou de outro grão, não vale', () {
    expect(
      referenceShot(
        data,
        mantiqueira.copyWith(references: {BrewMethod.espresso: 'nada'}),
        BrewMethod.espresso,
      ),
      isNull,
    );
    expect(
      referenceShot(
        data,
        cerrado.copyWith(references: {BrewMethod.espresso: 's1'}),
        BrewMethod.espresso,
      ),
      isNull,
    );
  });

  test('marcar outra troca a referência; null tira', () {
    final changed = setReference(data, 'b1', BrewMethod.espresso, 's1');
    expect(beanById(changed, 'b1')!.references, {BrewMethod.espresso: 's1'});

    final cleared = setReference(changed, 'b1', BrewMethod.espresso, null);
    expect(beanById(cleared, 'b1')!.references, isEmpty);
  });

  test('extração de outro grão não pode ser a referência', () {
    expect(
      () => setReference(data, 'b2', BrewMethod.espresso, 's1'),
      throwsArgumentError,
    );
    expect(
      () => setReference(data, 'b1', BrewMethod.espresso, 'nada'),
      throwsArgumentError,
    );
  });

  test('o cartão: a referência do último método, ou a que houver (#63)', () {
    final base = shotsData();
    final data = base.copyWith(
      shots: [
        ...base.shots,
        Shot(
          id: 's9',
          beanId: 'b1',
          method: BrewMethod.pourOver,
          doseGrams: 30,
          yieldGrams: 480,
          createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
        ),
      ],
    );
    final bean = beanById(data, 'b1')!;

    // O último é um coado, sem referência de coado: vale a do espresso.
    expect(cardReference(data, bean)?.id, 's2');
    final both = setReference(data, 'b1', BrewMethod.pourOver, 's9');
    expect(cardReference(both, beanById(both, 'b1')!)?.id, 's9');
    expect(referenceShots(both, beanById(both, 'b1')!).map((s) => s.id), [
      's2',
      's9',
    ]);
    expect(cardReference(data, beanById(data, 'b2')!), isNull);
  });
}
