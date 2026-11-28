import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vai e volta do JSON', () {
    final grinder = Grinder(
      id: 'g1',
      name: 'Kingrinder K6',
      createdAt: DateTime.utc(2026, 11, 28, 9),
    );

    expect(grinder.toJson(), {
      'id': 'g1',
      'name': 'Kingrinder K6',
      'createdAt': '2026-11-28T09:00:00.000Z',
    });
    expect(Grinder.fromJson(grinder.toJson()), grinder);
  });
}
