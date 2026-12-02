import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

BrewData withBag(BrewData data, String id, double grams) =>
    updateBean(data, id, (b) => b.copyWith(bagGrams: grams));

void main() {
  test('sem peso do pacote: nada a mostrar', () {
    final data = beansData();

    expect(bagLeftOf(data, beanById(data, 'b3')!), isNull);
  });

  test('desconta as doses; a dose de costume é a da referência', () {
    // b1 tem 18 + 18,5 + 18 g; a referência (s2) é de 18,5 g.
    final data = withBag(shotsData(), 'b1', 250);
    final left = bagLeftOf(data, beanById(data, 'b1')!)!;

    expect(left.leftGrams, 195.5);
    expect(left.doseGrams, 18.5);
    expect(left.doses, 10);
    expect(left.fraction, closeTo(0.782, 0.001));
    expect(left.low, isFalse);
    expect(left.empty, isFalse);
  });

  test('sem referência, a dose da extração mais recente', () {
    final data = withBag(
      setReference(shotsData(), 'b1', BrewMethod.espresso, null),
      'b1',
      100,
    );
    final left = bagLeftOf(data, beanById(data, 'b1')!)!;

    expect(left.doseGrams, 18);
    expect(left.leftGrams, 45.5);
    expect(left.doses, 2);
    expect(left.low, isFalse);
  });

  test('menos de duas doses: acabando; menos de uma: vazio', () {
    final data = withBag(
      setReference(shotsData(), 'b1', BrewMethod.espresso, null),
      'b1',
      85,
    );
    final oneDose = bagLeftOf(data, beanById(data, 'b1')!)!;
    expect(oneDose.doses, 1);
    expect(oneDose.low, isTrue);
    expect(oneDose.empty, isFalse);

    final beans = beansData();
    final none = bagLeftOf(beans, beanById(beans, 'b2')!)!;
    expect(none.leftGrams, 12);
    expect(none.doses, 0);
    expect(none.empty, isTrue);
  });

  test('nunca menos que zero', () {
    final data = withBag(shotsData(), 'b1', 20);
    final left = bagLeftOf(data, beanById(data, 'b1')!)!;

    expect(left.leftGrams, 0);
    expect(left.fraction, 0);
    expect(left.empty, isTrue);
  });

  test('antes da primeira extração: o pacote cheio, sem contar doses', () {
    final data = withBag(shotsData(), 'b2', 250);
    final left = bagLeftOf(data, beanById(data, 'b2')!)!;

    expect(left.leftGrams, 250);
    expect(left.doseGrams, isNull);
    expect(left.doses, isNull);
    expect(left.fraction, 1);
    expect(left.low, isFalse);
    expect(left.empty, isFalse);
  });
}
