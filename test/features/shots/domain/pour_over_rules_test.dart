import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

/// O Mantiqueira (b1) de [shotsData], com um coado (s9) mais recente que
/// tudo.
BrewData withPourOver() {
  final base = shotsData();
  return base.copyWith(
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
}

void main() {
  group('o tempo (#62)', () {
    test('no espresso, obrigatório', () {
      expect(checkShot(const ShotDraft(doseGrams: 18, yieldGrams: 36)), {
        ShotFieldProblem.time,
      });
    });

    test('no coado, opcional; se vier, tem de valer', () {
      const pourOver = ShotDraft(
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
      );
      expect(checkShot(pourOver), isEmpty);
      expect(
        checkShot(
          const ShotDraft(
            method: BrewMethod.pourOver,
            doseGrams: 30,
            yieldGrams: 480,
            timeSeconds: 0,
          ),
        ),
        {ShotFieldProblem.time},
      );
    });
  });

  test('o coado não guarda o filtro do porta-filtro', () {
    final shot = applyDraft(
      Shot(
        id: 'x',
        beanId: 'b1',
        doseGrams: 0,
        yieldGrams: 0,
        createdAt: DateTime.utc(2026),
      ),
      const ShotDraft(
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        basketSize: BasketSize.oneCup,
        basketWall: BasketWall.singleWall,
      ),
    );

    expect(shot.method, BrewMethod.pourOver);
    expect(shot.timeSeconds, isNull);
    expect(shot.basketSize, isNull);
    expect(shot.basketWall, isNull);
    expect(shot.ratio, 16);
  });

  test('a última do grão em cada método', () {
    final data = withPourOver();

    expect(latestShot(data, 'b1', BrewMethod.pourOver)?.id, 's9');
    expect(latestShot(data, 'b1', BrewMethod.espresso)?.id, 's1');
    expect(latestShot(data, 'b2', BrewMethod.pourOver), isNull);
  });

  test('o rascunho guarda o método', () {
    final coado = shotById(withPourOver(), 's9')!;

    expect(ShotDraft.of(coado).method, BrewMethod.pourOver);
    expect(ShotDraft.prefilledFrom(coado).method, BrewMethod.pourOver);
  });

  group('referência por método', () {
    test('marcar a do coado não mexe na do espresso', () {
      final data = setReference(
        withPourOver(),
        'b1',
        BrewMethod.pourOver,
        's9',
      );
      final bean = beanById(data, 'b1')!;

      expect(bean.references, {
        BrewMethod.espresso: 's2',
        BrewMethod.pourOver: 's9',
      });
      expect(referenceShot(data, bean, BrewMethod.pourOver)?.id, 's9');
      expect(referenceShot(data, bean, BrewMethod.espresso)?.id, 's2');

      final cleared = setReference(data, 'b1', BrewMethod.pourOver, null);
      expect(beanById(cleared, 'b1')!.references, {BrewMethod.espresso: 's2'});
    });

    test('uma extração de outro método não vira a referência', () {
      expect(
        () => setReference(withPourOver(), 'b1', BrewMethod.espresso, 's9'),
        throwsArgumentError,
      );
      // Um mapa que aponta para o método errado não conta.
      final data = withPourOver();
      final wrong = beanById(
        data,
        'b1',
      )!.copyWith(references: {BrewMethod.pourOver: 's1'});
      expect(referenceShot(data, wrong, BrewMethod.pourOver), isNull);
    });

    test('apagar tira só a referência daquele método', () {
      final data = setReference(
        withPourOver(),
        'b1',
        BrewMethod.pourOver,
        's9',
      );

      expect(beanById(deleteShot(data, 's9'), 'b1')!.references, {
        BrewMethod.espresso: 's2',
      });
    });
  });

  test('peso restante: a dose do método da última extração', () {
    final data = updateBean(
      withPourOver(),
      'b1',
      (b) => b.copyWith(bagGrams: 250),
    );

    // A última é o coado de 30 g, sem referência de coado.
    final left = bagLeftOf(data, beanById(data, 'b1')!)!;
    expect(left.doseGrams, 30);
    expect(left.leftGrams, 250 - 18 - 18.5 - 18 - 30);
  });
}
