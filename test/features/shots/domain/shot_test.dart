import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final shot = Shot(
    id: 's1',
    beanId: 'b1',
    doseGrams: 18,
    yieldGrams: 36,
    timeSeconds: 28,
    createdAt: DateTime.utc(2026, 11, 28, 9, 5),
  );

  test('espresso por padrão, e os opcionais vazios', () {
    expect(shot.method, BrewMethod.espresso);
    expect(shot.grinderId, isNull);
    expect(shot.rating, isNull);
  });

  test('a proporção é calculada', () {
    expect(shot.ratio, 2);
    expect(shot.copyWith(yieldGrams: 40.5).ratio, 2.25);
    expect(shot.toJson().containsKey('ratio'), isFalse);
  });

  test('vai e volta do JSON', () {
    final full = shot.copyWith(
      grinderId: 'g1',
      grindSetting: '2.3.1',
      temperatureC: 93,
      rating: 4,
      notes: 'doce',
      basketSize: BasketSize.oneCup,
      basketWall: BasketWall.singleWall,
    );

    expect(full.toJson()['method'], 'espresso');
    expect(full.toJson()['basketSize'], 'oneCup');
    expect(Shot.fromJson(full.toJson()), full);
  });

  test('um filtro desconhecido (de uma versão nova) vira nulo', () {
    final json = shot.toJson()
      ..['basketSize'] = 'threeCups'
      ..['basketWall'] = 'tripleWall';

    expect(Shot.fromJson(json).basketSize, isNull);
    expect(Shot.fromJson(json).basketWall, isNull);
  });
}
