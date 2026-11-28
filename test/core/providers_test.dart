import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/helpers.dart';

void main() {
  test('o relógio dá a hora de agora', () {
    final now = createContainer().read(clockProvider)();

    expect(DateTime.now().difference(now).inSeconds, lessThan(5));
  });

  test('cada id novo é um UUID diferente', () {
    final newId = createContainer().read(newIdProvider);
    final (a, b) = (newId(), newId());

    expect(a, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(a, isNot(b));
  });
}
