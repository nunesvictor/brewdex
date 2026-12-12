import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  group('a descrição do leite (#123)', () {
    Milk milk({MilkKind? kind, bool lactoseFree = false}) => Milk(
      id: 'm1',
      name: 'Ninho',
      kind: kind,
      lactoseFree: lactoseFree,
      createdAt: fixtureDate,
    );

    test('o tipo em minúsculas e o "sem lactose"', () {
      expect(
        milkDescription(ptText, milk(kind: MilkKind.whole, lactoseFree: true)),
        'integral, sem lactose',
      );
      expect(
        milkDescription(enText, milk(kind: MilkKind.whole, lactoseFree: true)),
        'whole, lactose-free',
      );
    });

    test('só um dos dois, ou nenhum', () {
      expect(milkDescription(ptText, milk(kind: MilkKind.plant)), 'vegetal');
      expect(milkDescription(ptText, milk(lactoseFree: true)), 'sem lactose');
      expect(milkDescription(ptText, milk()), isNull);
    });
  });
}
