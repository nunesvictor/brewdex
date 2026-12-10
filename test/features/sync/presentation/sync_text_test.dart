import 'package:brewdex/features/sync/presentation/sync_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/helpers.dart';

void main() {
  test('os leites (v0.7) só entram na contagem quando há', () {
    expect(
      syncCounts(enText, (beans: 2, grinders: 1, shots: 3, milks: 0)),
      '2 beans · 1 grinder · 3 shots',
    );
    expect(
      syncCounts(enText, (beans: 2, grinders: 1, shots: 3, milks: 2)),
      '2 beans · 1 grinder · 3 shots · 2 milks',
    );
  });
}
