import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/roast_hint.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

Bean bean(String id, RoastLevel? level, {bool ground = false}) => Bean(
  id: id,
  roaster: 'Orfeu',
  name: id,
  createdAt: fixtureDate,
  roastLevel: level,
  ground: ground,
);

Shot shot(String id, String beanId, {String grinder = 'g1', int day = 1}) =>
    Shot(
      id: id,
      beanId: beanId,
      doseGrams: 15,
      yieldGrams: 30,
      timeSeconds: 27,
      grinderId: grinder,
      createdAt: DateTime.utc(2026, 12, day),
    );

void main() {
  final novo = bean('novo', RoastLevel.mediumLight);

  test('sem torra no grão, sem dica', () {
    expect(roastHint(const BrewData(), bean('x', null)), isNull);
  });

  test('sem outro grão (ou sem moedor), só a linha geral', () {
    final data = BrewData(beans: [novo]);
    expect(roastHint(data, novo, grinderId: 'g1'), (
      level: RoastLevel.mediumLight,
      base: null,
      steps: 0,
    ));
    final other = bean('cat', RoastLevel.medium);
    final withOther = BrewData(beans: [novo, other], shots: [shot('s', 'cat')]);
    expect(roastHint(withOther, novo)?.base, isNull);
  });

  test('compara com a receita do outro grão no mesmo moedor', () {
    final cat = bean(
      'cat',
      RoastLevel.medium,
    ).copyWith(references: {BrewMethod.espresso: 'ref'});
    final data = BrewData(
      beans: [novo, cat, bean('sem-torra', null)],
      shots: [
        // A referência é no g1; a última, no g2: vale a referência.
        shot('ref', 'cat'),
        shot('late', 'cat', grinder: 'g2', day: 5),
        shot('x', 'sem-torra'),
      ],
    );

    final hint = roastHint(data, novo, grinderId: 'g1');
    expect(hint?.base?.id, 'cat');
    // Média-clara é um nível mais clara que média.
    expect(hint?.steps, -1);
    expect(roastHint(data, novo, grinderId: 'g2')?.base, isNull);
  });

  test('sem referência, vale a última; a torra mais próxima ganha', () {
    final data = BrewData(
      beans: [
        novo,
        bean('escuro', RoastLevel.dark),
        bean('medio', RoastLevel.medium),
        bean('vazio', RoastLevel.mediumLight),
      ],
      shots: [shot('a', 'escuro', day: 9), shot('b', 'medio')],
    );

    final hint = roastHint(data, novo, grinderId: 'g1');
    expect(hint?.base?.id, 'medio');
    expect(hint?.steps, -1);
    expect(
      roastHint(data, bean('d', RoastLevel.dark), grinderId: 'g1')?.steps,
      0,
    );
  });

  test('no empate, a receita mais recente', () {
    final data = BrewData(
      beans: [
        novo,
        bean('claro', RoastLevel.light),
        bean('medio', RoastLevel.medium),
      ],
      shots: [shot('a', 'claro'), shot('b', 'medio', day: 3)],
    );
    expect(roastHint(data, novo, grinderId: 'g1')?.base?.id, 'medio');

    final older = data.copyWith(
      shots: [shot('a', 'claro', day: 4), shot('b', 'medio', day: 3)],
    );
    expect(roastHint(older, novo, grinderId: 'g1')?.base?.id, 'claro');
  });

  test('pó de pacote não compara moagem', () {
    final data = BrewData(
      beans: [bean('pó', RoastLevel.medium, ground: true), novo],
      shots: [shot('a', 'novo')],
    );
    final hint = roastHint(data, data.beans.first, grinderId: 'g1');
    expect(hint?.base, isNull);
    expect(hint?.level, RoastLevel.medium);
  });
}
