import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';

Shot shot({
  BrewMethod method = BrewMethod.espresso,
  int? seconds = 28,
  TasteLevel? acidity,
  TasteLevel? bitterness,
}) => Shot(
  id: 's',
  beanId: 'b',
  method: method,
  doseGrams: 15,
  yieldGrams: 30,
  timeSeconds: seconds,
  acidity: acidity,
  bitterness: bitterness,
  createdAt: DateTime.utc(2026),
);

const TasteLevel low = TasteLevel.low;
const TasteLevel medium = TasteLevel.medium;
const TasteLevel high = TasteLevel.high;

void main() {
  test('sem acidez e amargor que digam algo: sem dica', () {
    for (final s in [
      shot(),
      shot(acidity: medium, bitterness: medium),
      shot(acidity: high, bitterness: high),
      shot(acidity: low),
      shot(bitterness: medium),
    ]) {
      expect(dialInAdvice(s, ground: false), isNull);
    }
  });

  group('espresso (alvo de 25 a 32 s)', () {
    test('ácido e rápido: moer mais fino', () {
      expect(dialInAdvice(shot(seconds: 21, acidity: high), ground: false), (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sourFast,
      ));
      // Acidez maior que o amargor também conta.
      expect(
        dialInAdvice(
          shot(seconds: 20, acidity: medium, bitterness: low),
          ground: false,
        )?.tip,
        DialInTip.grindFiner,
      );
    });

    test('amargo e lento: moer mais grosso', () {
      expect(dialInAdvice(shot(seconds: 36, bitterness: high), ground: false), (
        tip: DialInTip.grindCoarser,
        reason: DialInReason.bitterSlow,
      ));
    });

    test('pó de pacote: a dose no lugar da moagem (#85)', () {
      expect(dialInAdvice(shot(seconds: 17, acidity: high), ground: true), (
        tip: DialInTip.moreDose,
        reason: DialInReason.sourFast,
      ));
      expect(dialInAdvice(shot(seconds: 36, bitterness: high), ground: true), (
        tip: DialInTip.lessDose,
        reason: DialInReason.bitterSlow,
      ));
      // No tempo, o rendimento vale para o pó também.
      expect(
        dialInAdvice(shot(acidity: high), ground: true)?.tip,
        DialInTip.moreYield,
      );
    });

    test('no tempo, ou do lado contrário: o rendimento', () {
      expect(dialInAdvice(shot(acidity: high), ground: false), (
        tip: DialInTip.moreYield,
        reason: DialInReason.sour,
      ));
      expect(
        dialInAdvice(shot(seconds: 36, acidity: high), ground: false)?.tip,
        DialInTip.moreYield,
      );
      expect(dialInAdvice(shot(bitterness: high), ground: false), (
        tip: DialInTip.lessYield,
        reason: DialInReason.bitter,
      ));
      expect(
        dialInAdvice(shot(seconds: 20, bitterness: high), ground: false)?.tip,
        DialInTip.lessYield,
      );
    });
  });

  group('coado', () {
    Shot coado({TasteLevel? acidity, TasteLevel? bitterness}) => shot(
      method: BrewMethod.pourOver,
      seconds: null,
      acidity: acidity,
      bitterness: bitterness,
    );

    test('em grão: a moagem', () {
      expect(dialInAdvice(coado(acidity: high), ground: false), (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sour,
      ));
      expect(dialInAdvice(coado(bitterness: high), ground: false), (
        tip: DialInTip.grindCoarser,
        reason: DialInReason.bitter,
      ));
    });

    test('pó de pacote: a água e o pó', () {
      expect(
        dialInAdvice(coado(acidity: high), ground: true)?.tip,
        DialInTip.hotterOrMoreCoffee,
      );
      expect(
        dialInAdvice(coado(bitterness: high), ground: true)?.tip,
        DialInTip.moreWater,
      );
    });
  });

  test('com leite (#94): sem dica, o leite esconde acidez e amargor', () {
    final sour = shot(seconds: 21, acidity: high);
    expect(dialInAdvice(sour, ground: false), isNotNull);
    expect(
      dialInAdvice(sour.copyWith(drink: Drink.cappuccino), ground: false),
      isNull,
    );
  });
}
