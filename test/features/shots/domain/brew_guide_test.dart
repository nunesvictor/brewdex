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
}
