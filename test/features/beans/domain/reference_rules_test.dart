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
}
