import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';

/// 15 g → [yieldGrams] (1:2 por padrão, no alvo do normal).
Shot shot({
  BrewMethod method = BrewMethod.espresso,
  int? seconds = 28,
  double yieldGrams = 30,
  EspressoStyle? style,
  TasteLevel? acidity,
  TasteLevel? bitterness,
}) => Shot(
  id: 's',
  beanId: 'b',
  method: method,
  doseGrams: 15,
  yieldGrams: yieldGrams,
  style: style,
  timeSeconds: seconds,
  acidity: acidity,
  bitterness: bitterness,
  createdAt: DateTime.utc(2026),
);

const TasteLevel low = TasteLevel.low;
const TasteLevel medium = TasteLevel.medium;
const TasteLevel high = TasteLevel.high;

void main() {
  test(
    'o carimbo do espresso: o tempo manda; no tempo, a proporção (#143)',
    () {
      ShotStamp stamp(int seconds, double ratio) => espressoStamp(
        seconds: seconds,
        ratio: ratio,
        style: EspressoStyle.normal,
      );
      expect(stamp(24, 2), ShotStamp.fast);
      expect(stamp(33, 2), ShotStamp.slow);
      expect(stamp(28, 3), ShotStamp.offStyle);
      expect(stamp(28, 1.5), ShotStamp.offStyle);
      // 1:2,54 aparece como 1:2,5: no alvo, como na tela.
      expect(stamp(28, 2.54), ShotStamp.onTarget);
      expect(pourOverTargetSeconds, (min: 150, max: 240));
    },
  );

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
      // No alvo de proporção, a dose também (#131).
      expect(dialInAdvice(shot(acidity: high), ground: true), (
        tip: DialInTip.moreDose,
        reason: DialInReason.sourAtRatio,
      ));
      expect(dialInAdvice(shot(bitterness: high), ground: true), (
        tip: DialInTip.lessDose,
        reason: DialInReason.bitterAtRatio,
      ));
      // Fora do alvo de proporção, o rendimento vale para o pó também.
      expect(
        dialInAdvice(shot(yieldGrams: 25, acidity: high), ground: true)?.tip,
        DialInTip.moreYield,
      );
    });

    test('no tempo, fora do alvo de proporção: o rendimento', () {
      // 1:1,7, abaixo do alvo do normal (1:1,8).
      expect(dialInAdvice(shot(yieldGrams: 25, acidity: high), ground: false), (
        tip: DialInTip.moreYield,
        reason: DialInReason.sour,
      ));
      // 1:2,7, acima do alvo do normal (1:2,5).
      expect(
        dialInAdvice(shot(yieldGrams: 40, bitterness: high), ground: false),
        (tip: DialInTip.lessYield, reason: DialInReason.bitter),
      );
    });

    test('no alvo de proporção: a moagem (#131)', () {
      expect(dialInAdvice(shot(acidity: high), ground: false), (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sourAtRatio,
      ));
      expect(dialInAdvice(shot(bitterness: high), ground: false), (
        tip: DialInTip.grindCoarser,
        reason: DialInReason.bitterAtRatio,
      ));
    });

    test('do lado contrário do tempo: a proporção decide', () {
      expect(
        dialInAdvice(shot(seconds: 36, acidity: high), ground: false)?.tip,
        DialInTip.grindFiner,
      );
      expect(
        dialInAdvice(
          shot(seconds: 36, yieldGrams: 25, acidity: high),
          ground: false,
        )?.tip,
        DialInTip.moreYield,
      );
      expect(
        dialInAdvice(shot(seconds: 20, bitterness: high), ground: false)?.tip,
        DialInTip.grindCoarser,
      );
      expect(
        dialInAdvice(
          shot(seconds: 20, yieldGrams: 40, bitterness: high),
          ground: false,
        )?.tip,
        DialInTip.lessYield,
      );
    });
  });

  group('pelo estilo (#131)', () {
    test('os alvos de cada estilo', () {
      expect(espressoTargetSeconds(EspressoStyle.ristretto), (
        min: 20,
        max: 30,
      ));
      expect(espressoTargetSeconds(EspressoStyle.lungo), (min: 30, max: 45));
      expect(espressoTargetRatio(EspressoStyle.ristretto), (
        min: 1.0,
        max: 1.5,
      ));
      expect(espressoTargetRatio(EspressoStyle.normal), (min: 1.8, max: 2.5));
      expect(espressoTargetRatio(EspressoStyle.lungo), (min: 2.5, max: 3.0));
    });

    test('um ristretto ácido no alvo: a moagem, não mais rendimento', () {
      // 1:1,4 em 25 s.
      final ristretto = shot(
        seconds: 25,
        yieldGrams: 21,
        acidity: high,
        style: EspressoStyle.ristretto,
      );
      expect(dialInAdvice(ristretto, ground: false), (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sourAtRatio,
      ));
      // O mesmo espresso, como normal, pediria mais rendimento.
      expect(
        dialInAdvice(ristretto.copyWith(style: null), ground: false)?.tip,
        DialInTip.moreYield,
      );
    });

    test('um lungo de 40 s não é lento', () {
      final lungo = shot(
        seconds: 40,
        yieldGrams: 42,
        bitterness: high,
        style: EspressoStyle.lungo,
      );
      expect(
        dialInAdvice(lungo, ground: false)?.reason,
        DialInReason.bitterAtRatio,
      );
      expect(
        dialInAdvice(lungo.copyWith(style: null), ground: false)?.reason,
        DialInReason.bitterSlow,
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

  test('com água (#132): a dica continua; no espresso tônica, não', () {
    final sour = shot(seconds: 21, acidity: high);
    for (final drink in [
      Drink.americano,
      Drink.longBlack,
      Drink.icedAmericano,
    ]) {
      expect(
        dialInAdvice(sour.copyWith(drink: drink), ground: false),
        isNotNull,
      );
    }
    expect(
      dialInAdvice(sour.copyWith(drink: Drink.espressoTonic), ground: false),
      isNull,
    );
  });

  test('o carimbo de uma extração salva (#144)', () {
    final shot = Shot(
      id: 's',
      beanId: 'b',
      doseGrams: 18,
      yieldGrams: 36,
      createdAt: DateTime.utc(2026),
    );
    expect(shotStamp(shot), isNull);
    expect(shotStamp(shot.copyWith(timeSeconds: 28)), ShotStamp.onTarget);
    expect(shotStamp(shot.copyWith(timeSeconds: 20)), ShotStamp.fast);
    final pourOver = shot.copyWith(
      method: BrewMethod.pourOver,
      doseGrams: 15,
      yieldGrams: 250,
    );
    expect(shotStamp(pourOver.copyWith(timeSeconds: 120)), ShotStamp.fast);
    expect(shotStamp(pourOver.copyWith(timeSeconds: 200)), ShotStamp.onTarget);
    expect(shotStamp(pourOver.copyWith(timeSeconds: 300)), ShotStamp.slow);
  });

  test('prensa: o tempo de infusão vem primeiro (#138)', () {
    DialInAdvice? press(
      int? seconds, {
      TasteLevel? acidity,
      TasteLevel? bitterness,
      bool ground = false,
    }) => dialInAdvice(
      shot(
        method: BrewMethod.frenchPress,
        seconds: seconds,
        acidity: acidity,
        bitterness: bitterness,
      ),
      ground: ground,
    );
    expect(press(200, acidity: high)?.tip, DialInTip.longerSteep);
    expect(press(260, acidity: high)?.tip, DialInTip.grindFiner);
    expect(press(null, acidity: high)?.tip, DialInTip.grindFiner);
    expect(
      press(260, acidity: high, ground: true)?.tip,
      DialInTip.hotterOrMoreCoffee,
    );
    expect(press(320, bitterness: high)?.tip, DialInTip.shorterSteep);
    expect(press(280, bitterness: high)?.tip, DialInTip.grindCoarser);
    expect(
      press(200, bitterness: high, ground: true)?.tip,
      DialInTip.moreWater,
    );
    expect(brewTargetSeconds(BrewMethod.frenchPress), (min: 240, max: 300));
  });
}
