import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final created = DateTime.utc(2026, 11, 28, 9);

  test('só torrefação e nome são obrigatórios; o resto começa vazio', () {
    final bean = Bean(id: 'b1', roaster: 'X', name: 'Y', createdAt: created);

    expect(bean.archived, isFalse);
    expect(bean.process, isNull);
    expect(bean.roastDate, isNull);
    expect(bean.references, isEmpty);
    expect(bean.ground, isFalse);
  });

  test('vai e volta do JSON, com a data de torra só com o dia', () {
    final bean = Bean(
      id: 'b1',
      roaster: 'Torrefação X',
      name: 'Mantiqueira',
      createdAt: created,
      origin: 'Sul de Minas',
      process: CoffeeProcess.natural,
      variety: 'Catuaí Amarelo',
      roastDate: DateTime(2026, 11, 20),
      openedDate: DateTime(2026, 11, 25),
      references: {BrewMethod.espresso: 's1', BrewMethod.pourOver: 's2'},
      ground: true,
      archived: true,
      notes: 'doce',
    );
    final json = bean.toJson();

    expect(json['process'], 'natural');
    expect(json['roastDate'], '2026-11-20');
    expect(json['openedDate'], '2026-11-25');
    expect(Bean.fromJson(json), bean);
  });

  test('um processo desconhecido (de uma versão nova) vira "outro"', () {
    final bean = Bean.fromJson({
      'id': 'b1',
      'roaster': 'X',
      'name': 'Y',
      'createdAt': '2026-11-28T09:00:00.000Z',
      'process': 'carbonic-maceration',
    });

    expect(bean.process, CoffeeProcess.other);
  });
}
