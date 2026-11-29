import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  final data = shotsData();
  final mantiqueira = beanById(data, 'b1')!;
  final cerrado = beanById(data, 'b2')!;

  test('a referência do grão', () {
    expect(referenceShot(data, mantiqueira)?.id, 's2');
    expect(referenceShot(data, cerrado), isNull);
  });

  test('referência que não existe mais, ou de outro grão, não vale', () {
    expect(
      referenceShot(data, mantiqueira.copyWith(referenceShotId: 'nada')),
      isNull,
    );
    expect(
      referenceShot(data, cerrado.copyWith(referenceShotId: 's1')),
      isNull,
    );
  });

  test('marcar outra troca a referência; null tira', () {
    final changed = setReference(data, 'b1', 's1');
    expect(beanById(changed, 'b1')!.referenceShotId, 's1');

    final cleared = setReference(changed, 'b1', null);
    expect(beanById(cleared, 'b1')!.referenceShotId, isNull);
  });

  test('extração de outro grão não pode ser a referência', () {
    expect(() => setReference(data, 'b2', 's1'), throwsArgumentError);
    expect(() => setReference(data, 'b1', 'nada'), throwsArgumentError);
  });
}
