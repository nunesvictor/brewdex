import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 11, 30, 10);

Bean bean({DateTime? roast, DateTime? opened, bool archived = false}) => Bean(
  id: 'b',
  roaster: 'R',
  name: 'N',
  createdAt: DateTime.utc(2026, 10),
  roastDate: roast,
  openedDate: opened,
  archived: archived,
);

DateTime daysAgo(int days) => DateTime(2026, 11, 30 - days);

void main() {
  test('pela data de torra: descansa até 6 dias, auge de 7 a 35', () {
    Freshness? byRoast(int days) =>
        freshnessOf(bean(roast: daysAgo(days)), today);

    expect(byRoast(0), Freshness.resting);
    expect(byRoast(6), Freshness.resting);
    expect(byRoast(7), Freshness.peak);
    expect(byRoast(35), Freshness.peak);
    expect(byRoast(36), Freshness.past);
  });

  test('pela abertura: pouco até 21 dias, acabe logo até 35', () {
    Freshness? byOpening(int days) =>
        freshnessOf(bean(opened: daysAgo(days)), today);

    expect(byOpening(0), Freshness.openedRecently);
    expect(byOpening(21), Freshness.openedRecently);
    expect(byOpening(22), Freshness.finishSoon);
    expect(byOpening(35), Freshness.finishSoon);
    expect(byOpening(36), Freshness.past);
  });

  test('com as duas datas, vale a de torra', () {
    expect(
      freshnessOf(bean(roast: daysAgo(3), opened: daysAgo(30)), today),
      Freshness.resting,
    );
  });

  test('depois do auge, o pacote fechado conta pela abertura (#112)', () {
    Freshness? both(int roast, int opened) => freshnessOf(
      bean(roast: daysAgo(roast), opened: daysAgo(opened)),
      today,
    );

    // O Acauã: torrado há 36 dias, aberto hoje.
    expect(both(36, 0), Freshness.openedRecently);
    expect(both(90, 21), Freshness.openedRecently);
    expect(both(60, 22), Freshness.finishSoon);
    expect(both(60, 35), Freshness.finishSoon);
    expect(both(60, 36), Freshness.past);
    // Mais de 3 meses de torra: passado do ponto, mesmo fechado.
    expect(both(91, 0), Freshness.past);
    // No auge, a abertura antiga não muda nada.
    expect(both(35, 60), Freshness.peak);
  });

  test('sem datas ou arquivado: sem selo', () {
    expect(freshnessOf(bean(), today), isNull);
    expect(
      freshnessOf(bean(roast: daysAgo(10), archived: true), today),
      isNull,
    );
  });

  group('pó (#64)', () {
    Freshness? ground({DateTime? roast, DateTime? opened}) => freshnessOf(
      bean(roast: roast, opened: opened).copyWith(ground: true),
      today,
    );

    test('pela abertura: pouco até 7, acabe logo até 14', () {
      expect(ground(opened: daysAgo(7)), Freshness.openedRecently);
      expect(ground(opened: daysAgo(8)), Freshness.finishSoon);
      expect(ground(opened: daysAgo(14)), Freshness.finishSoon);
      expect(ground(opened: daysAgo(15)), Freshness.past);
    });

    test('a abertura manda mais que a torra', () {
      expect(ground(roast: daysAgo(3), opened: daysAgo(20)), Freshness.past);
    });

    test('só com a torra: no auge até 30 dias', () {
      expect(ground(roast: daysAgo(30)), Freshness.peak);
      expect(ground(roast: daysAgo(31)), Freshness.past);
      expect(ground(), isNull);
    });
  });
}
