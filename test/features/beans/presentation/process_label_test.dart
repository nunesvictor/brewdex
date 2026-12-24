import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/helpers.dart';

void main() {
  test('cada processo tem nome nos dois idiomas', () {
    expect(
      [for (final p in CoffeeProcess.values) p.label(enText)],
      ['Natural', 'Washed', 'Honey', 'Anaerobic', 'Other'],
    );
    expect(
      [for (final p in CoffeeProcess.values) p.label(ptText)],
      ['Natural', 'Lavado', 'Cereja descascado', 'Fermentado', 'Outro'],
    );
  });
}
