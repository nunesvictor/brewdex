import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  final data = shotsData();
  final s1 = data.shots[0];
  final s2 = data.shots[1];
  final s3 = data.shots[2];

  test('a receita sem o ",0" dos números redondos', () {
    expect(referenceRecipe(ptText, s1), '18 g → 36 g em 28 s');
    expect(referenceRecipe(ptText, s2), '18,5 g → 38 g em 24 s');
    expect(referenceRecipe(enText, s2), '18.5 g → 38 g in 24 s');
  });

  test('embaixo: moedor e regulagem, e a proporção, sem a temperatura', () {
    expect(referenceDetails(ptText, data, s1), 'Kingrinder K6 na 12 · 1:2,0');
    expect(referenceDetails(ptText, data, s2), 'Comandante · 1:2,1');
    expect(referenceDetails(ptText, data, s3), 'Regulagem 11 · 1:1,9');
    expect(
      referenceDetails(ptText, data, s3.copyWith(grindSetting: null)),
      '1:1,9',
    );
  });
}
