import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

Matcher failsWith(DataProblem problem, {int? version}) => throwsA(
  isA<DataFailure>()
      .having((f) => f.problem, 'problem', problem)
      .having((f) => f.version, 'version', version),
);

void main() {
  final data = BrewData(
    grinders: [
      Grinder(id: 'g1', name: 'K6', createdAt: DateTime.utc(2026, 11, 28)),
    ],
  );

  test('grava com a versão atual e lê de volta', () {
    final json = encodeBrewData(data);

    expect(json['schemaVersion'], currentSchemaVersion);
    expect(json.keys, containsAll(['grinders', 'beans', 'shots', 'milks']));
    expect(decodeBrewData(json), data);
  });

  test('listas que faltam começam vazias', () {
    expect(decodeBrewData({'schemaVersion': 1}), const BrewData());
  });

  test('o que não é um documento do BrewDex é ilegível', () {
    expect(() => decodeBrewData([1, 2]), failsWith(DataProblem.unreadable));
    expect(
      () => decodeBrewData({'beans': <Object>[]}),
      failsWith(DataProblem.unreadable),
    );
    expect(
      () => decodeBrewData({'schemaVersion': '1'}),
      failsWith(DataProblem.unreadable),
    );
    expect(
      () => decodeBrewData({'schemaVersion': 0}),
      failsWith(DataProblem.unreadable),
    );
    expect(
      () => decodeBrewData({
        'schemaVersion': 1,
        'grinders': [
          {'id': 'g1'},
        ],
      }),
      failsWith(DataProblem.unreadable),
    );
  });

  test('recusa um documento de uma versão mais nova do app', () {
    expect(
      () => decodeBrewData({'schemaVersion': currentSchemaVersion + 1}),
      failsWith(DataProblem.newerVersion, version: currentSchemaVersion + 1),
    );
  });

  test('migra passo a passo um documento antigo', () {
    // Uma v11 de mentira: a v1→2 renomeia `mills` para `grinders`; as
    // seguintes não mudam nada.
    final steps = <int, Migration>{
      1: (json) => {...json, 'grinders': json['mills']}..remove('mills'),
      2: (json) => json,
      3: (json) => json,
      4: (json) => json,
      5: (json) => json,
      6: (json) => json,
      7: (json) => json,
      8: (json) => json,
      9: (json) => json,
      10: (json) => json,
    };

    final migrated = decodeBrewData(
      {
        'schemaVersion': 1,
        'mills': [data.grinders.single.toJson()],
      },
      current: 11,
      steps: steps,
    );

    expect(migrated, data);
  });

  test('a falha diz o problema', () {
    expect(
      const DataFailure(DataProblem.newerVersion, version: 9).toString(),
      'DataFailure(DataProblem.newerVersion, version: 9)',
    );
  });

  test('um documento da v0.1 (formato 1) é lido no formato atual', () {
    final v1 = {
      'schemaVersion': 1,
      'grinders': <Object>[],
      'beans': [
        {
          'id': 'b1',
          'roaster': 'Orfeu',
          'name': 'Catucaí',
          'createdAt': '2026-11-28T09:00:00.000Z',
          'roastDate': null,
          'archived': false,
        },
      ],
      'shots': <Object>[],
    };

    final file = decodeBrewFile(v1);

    expect(currentSchemaVersion, 10);
    expect(file.data.beans.single.name, 'Catucaí');
    expect(file.data.beans.single.openedDate, isNull);
    // Sem histórico, o grão "mudou" quando foi criado (#43).
    expect(file.updatedAt['beans'], {'b1': '2026-11-28T09:00:00.000Z'});
    expect(file.deleted, isEmpty);
    expect(encodeBrewFile(file)['schemaVersion'], 10);
  });

  test('um documento da v0.2 (formato 2) ganha os campos do sync', () {
    final v2 = {
      'schemaVersion': 2,
      'grinders': [data.grinders.single.toJson()],
      'beans': <Object>[],
      'shots': <Object>[],
    };

    final json = encodeBrewFile(decodeBrewFile(v2));

    expect(json['deleted'], isEmpty);
    expect(json['devices'], isEmpty);
    expect(
      ((json['grinders'] as List).single as Map)['updatedAt'],
      data.grinders.single.createdAt.toUtc().toIso8601String(),
    );
  });

  group('formato 4 (#62)', () {
    Map<String, dynamic> bean(String id, {String? reference}) => {
      'id': id,
      'roaster': 'Orfeu',
      'name': 'Catucaí',
      'createdAt': '2026-11-28T09:00:00.000Z',
      'referenceShotId': ?reference,
    };

    test('a referência da v0.3 vira a do espresso', () {
      final v3 = {
        'schemaVersion': 3,
        'grinders': <Object>[],
        'beans': [bean('b1', reference: 's1'), bean('b2')],
        'shots': [
          {
            'id': 's1',
            'beanId': 'b1',
            'doseGrams': 15.0,
            'yieldGrams': 39.0,
            'timeSeconds': 27,
            'createdAt': '2026-11-28T09:00:00.000Z',
          },
        ],
        'deleted': <String, dynamic>{},
        'devices': <String, dynamic>{},
        'arrived': <String, dynamic>{},
      };

      final data = decodeBrewData(v3);

      expect(data.beans.first.references, {BrewMethod.espresso: 's1'});
      expect(data.beans.last.references, isEmpty);
      expect(data.beans.first.ground, isFalse);
      expect(data.shots.single.method, BrewMethod.espresso);
      final json = encodeBrewData(data);
      expect(((json['beans'] as List).first as Map)['references'], {
        'espresso': 's1',
      });
      expect(
        ((json['beans'] as List).first as Map).containsKey('referenceShotId'),
        isFalse,
      );
    });

    test('um documento antigo quebrado é ilegível, sem erro solto', () {
      expect(
        () => decodeBrewData({'schemaVersion': 3, 'beans': 'x'}),
        throwsA(isA<DataFailure>()),
      );
      expect(
        () => decodeBrewData({
          'schemaVersion': 3,
          'beans': ['x'],
        }),
        throwsA(isA<DataFailure>()),
      );
    });
  });

  test('um documento da v0.4 (formato 4) começa sem degustação (#75)', () {
    final v4 = {
      'schemaVersion': 4,
      'grinders': <Object>[],
      'beans': [
        {
          'id': 'b1',
          'roaster': 'Orfeu',
          'name': 'Catucaí',
          'createdAt': '2026-11-28T09:00:00.000Z',
        },
      ],
      'shots': [
        {
          'id': 's1',
          'beanId': 'b1',
          'method': 'pourOver',
          'doseGrams': 30.0,
          'yieldGrams': 480.0,
          'createdAt': '2026-11-28T09:00:00.000Z',
        },
      ],
    };

    final data = decodeBrewData(v4);

    expect(data.beans.single.packNotes, isEmpty);
    expect(data.shots.single.flavors, isEmpty);
    expect(data.shots.single.acidity, isNull);
  });

  group('formato 6 (#93)', () {
    final shot = {
      'id': 's1',
      'beanId': 'b1',
      'doseGrams': 15.0,
      'yieldGrams': 30.0,
      'timeSeconds': 27,
      'createdAt': '2026-12-10T09:00:00.000Z',
    };

    test('um documento da v0.6 (formato 5) começa sem leites nem bebida', () {
      final data = decodeBrewData({
        'schemaVersion': 5,
        'grinders': <Object>[],
        'beans': <Object>[],
        'shots': [shot],
      });

      expect(data.milks, isEmpty);
      expect(data.shots.single.drink, isNull);
      expect(data.shots.single.milkAmount, isNull);
    });

    test('grava e lê os leites e a bebida', () {
      final data = BrewData(
        milks: [
          Milk(
            id: 'm1',
            name: 'Italac integral',
            kind: MilkKind.whole,
            createdAt: DateTime.utc(2026, 12, 10),
          ),
        ],
        shots: [
          Shot.fromJson(shot).copyWith(
            drink: Drink.cappuccino,
            milkId: 'm1',
            milkAmount: 125,
            milkUnit: MilkUnit.g,
            foam: Foam.thick,
          ),
        ],
      );

      final json = encodeBrewData(data);

      expect(((json['shots'] as List).single as Map)['drink'], 'cappuccino');
      expect(decodeBrewData(json), data);
    });

    test('valores de uma versão mais nova viram vazio', () {
      final data = decodeBrewData({
        'schemaVersion': 6,
        'milks': [
          {
            'id': 'm1',
            'name': 'Aveia',
            'kind': 'oat',
            'createdAt': '2026-12-10T09:00:00.000Z',
          },
        ],
        'shots': [
          {...shot, 'drink': 'cortadito', 'milkUnit': 'oz', 'foam': 'dry'},
        ],
      });

      expect(data.milks.single.kind, isNull);
      expect(data.shots.single.drink, isNull);
      expect(data.shots.single.milkUnit, isNull);
      expect(data.shots.single.foam, isNull);
    });
  });

  group('formato 7 (#103, #106)', () {
    final bean = {
      'id': 'b2',
      'roaster': 'Orfeu',
      'name': 'Japy',
      'createdAt': '2026-12-10T09:00:00.000Z',
    };

    test(
      'um grão da v0.7 (formato 6) começa sem torra nem pacote anterior',
      () {
        final data = decodeBrewData({
          'schemaVersion': 6,
          'beans': [bean],
        });

        expect(data.beans.single.roastLevel, isNull);
        expect(data.beans.single.previousBeanId, isNull);
      },
    );

    test('grava e lê a torra e o pacote anterior; torra nova vira vazio', () {
      final data = decodeBrewData({
        'schemaVersion': 7,
        'beans': [
          {...bean, 'roastLevel': 'mediumLight', 'previousBeanId': 'b1'},
          {...bean, 'id': 'b3', 'roastLevel': 'cinnamon'},
        ],
      });

      expect(data.beans.first.roastLevel, RoastLevel.mediumLight);
      expect(data.beans.first.previousBeanId, 'b1');
      expect(data.beans.last.roastLevel, isNull);
      expect(decodeBrewData(encodeBrewData(data)), data);
    });
  });

  group('formato 8 (#118)', () {
    Map<String, dynamic> milk(String id, String? kind) => {
      'id': id,
      'name': 'Leite $id',
      'createdAt': '2026-12-12T09:00:00.000Z',
      'kind': ?kind,
    };

    test('o leite "sem lactose" da v0.8.1 fica sem lactose e sem tipo', () {
      final data = decodeBrewData({
        'schemaVersion': 7,
        'milks': [milk('m1', 'lactoseFree'), milk('m2', 'whole')],
      });

      expect(data.milks.first.kind, isNull);
      expect(data.milks.first.lactoseFree, isTrue);
      expect(data.milks.last.kind, MilkKind.whole);
      expect(data.milks.last.lactoseFree, isFalse);
    });

    test('sem leites, nada a converter', () {
      expect(decodeBrewData({'schemaVersion': 7}).milks, isEmpty);
    });

    test('grava e lê o sem lactose', () {
      final data = decodeBrewData({
        'schemaVersion': 8,
        'milks': [
          {...milk('m1', 'whole'), 'lactoseFree': true},
        ],
      });

      expect(data.milks.single.lactoseFree, isTrue);
      expect(decodeBrewData(encodeBrewData(data)), data);
    });
  });

  group('formato 9 (#131, #132)', () {
    Map<String, dynamic> shot(String id, [Map<String, dynamic>? extra]) => {
      'id': id,
      'beanId': 'b1',
      'doseGrams': 18.0,
      'yieldGrams': 27.0,
      'timeSeconds': 25,
      'createdAt': '2026-12-22T09:00:00.000Z',
      ...?extra,
    };

    test('a extração da v0.8 é do estilo normal', () {
      final data = decodeBrewData({
        'schemaVersion': 8,
        'shots': [shot('s1')],
      });

      expect(data.shots.single.style, isNull);
      expect(data.shots.single.espressoStyle, EspressoStyle.normal);
    });

    test('grava e lê o estilo; estilo novo vira o normal', () {
      final data = decodeBrewData({
        'schemaVersion': 9,
        'shots': [
          shot('s1', {'style': 'ristretto'}),
          shot('s2', {'style': 'doppio'}),
        ],
      });

      expect(data.shots.first.espressoStyle, EspressoStyle.ristretto);
      expect(data.shots.last.espressoStyle, EspressoStyle.normal);
      expect(decodeBrewData(encodeBrewData(data)), data);
    });

    test('grava e lê a bebida com água (#132)', () {
      final data = decodeBrewData({
        'schemaVersion': 9,
        'shots': [
          shot('s1', {'drink': 'espressoTonic', 'waterMl': 120}),
        ],
      });

      expect(data.shots.single.drink, Drink.espressoTonic);
      expect(data.shots.single.waterMl, 120);
      expect(decodeBrewData(encodeBrewData(data)), data);
    });
  });

  test('formato 10: grava e lê a prensa (#138)', () {
    final data = decodeBrewData({
      'schemaVersion': 9,
      'shots': [
        {
          'id': 's1',
          'beanId': 'b1',
          'method': 'frenchPress',
          'doseGrams': 30.0,
          'yieldGrams': 450.0,
          'timeSeconds': 240,
          'createdAt': '2026-12-24T09:00:00.000Z',
        },
      ],
    });

    expect(data.shots.single.method, BrewMethod.frenchPress);
    expect(encodeBrewData(data)['schemaVersion'], 10);
    expect(decodeBrewData(encodeBrewData(data)), data);
  });
}
