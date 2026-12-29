import 'package:brewdex/features/shots/domain/brew_guide.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  test('cada método tem as etapas de antes e as com hora', () {
    const target = (min: 240, max: 300);
    for (final method in BrewMethod.values) {
      final steps = brewGuide(method, target: target);
      expect(steps.first.at, isNull, reason: method.name);
      expect(steps.last.at, isNotNull, reason: method.name);
    }
    // Na prensa, o êmbolo desce no começo do alvo.
    expect(brewGuide(BrewMethod.frenchPress, target: target).last, (
      step: GuideStep.plunge,
      at: 240,
    ));
  });

  test('a etapa da vez é a última que já chegou na hora', () {
    final steps = brewGuide(BrewMethod.pourOver, target: (min: 150, max: 240));
    // Antes de começar e no zero: a floração, a primeira com hora.
    expect(steps[currentGuideStep(steps, 0)].step, GuideStep.bloom);
    expect(steps[currentGuideStep(steps, 29)].step, GuideStep.bloom);
    expect(steps[currentGuideStep(steps, 30)].step, GuideStep.pourCircles);
    expect(steps[currentGuideStep(steps, 500)].step, GuideStep.drain);
  });

  test('a primeira vez é sem nenhuma extração do método, em nenhum grão', () {
    final shots = shotsData().shots;
    expect(isFirstOfMethod(shots, BrewMethod.espresso), isFalse);
    expect(isFirstOfMethod(shots, BrewMethod.frenchPress), isTrue);
    expect(isFirstOfMethod(const [], BrewMethod.espresso), isTrue);
  });

  test('a receita de partida de cada método', () {
    expect(guideRecipe(BrewMethod.espresso), (dose: 18.0, water: 36.0));
    expect(guideRecipe(BrewMethod.pourOver), (dose: 15.0, water: 250.0));
    expect(guideRecipe(BrewMethod.frenchPress), (dose: 30.0, water: 450.0));
  });

  group('os avisos do cronômetro (#198)', () {
    const target = (min: 240, max: 300);

    test('prensa: sempre mexer, começo e fim; com o guia, o 0:45', () {
      expect(
        timerAlerts(BrewMethod.frenchPress, target: target, guide: false),
        [(at: 30, times: 1), (at: 240, times: 1), (at: 300, times: 2)],
      );
      expect(timerAlerts(BrewMethod.frenchPress, target: target, guide: true), [
        (at: 30, times: 1),
        (at: 45, times: 1),
        (at: 240, times: 1),
        (at: 300, times: 2),
      ]);
    });

    test('coado: círculos, drenar, começo e fim, com ou sem o guia', () {
      const pourOver = (min: 150, max: 240);
      const alerts = [
        (at: 30, times: 1),
        (at: 90, times: 1),
        (at: 150, times: 1),
        (at: 240, times: 2),
      ];
      for (final guide in [false, true]) {
        expect(
          timerAlerts(BrewMethod.pourOver, target: pourOver, guide: guide),
          alerts,
        );
      }
    });

    test('espresso: só o guia avisa', () {
      const espresso = (min: 25, max: 30);
      expect(
        timerAlerts(BrewMethod.espresso, target: espresso, guide: false),
        isEmpty,
      );
      expect(timerAlerts(BrewMethod.espresso, target: espresso, guide: true), [
        (at: 8, times: 1),
      ]);
    });
  });
}
