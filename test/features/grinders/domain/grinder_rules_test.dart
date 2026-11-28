import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

final created = DateTime.utc(2026, 11, 28);
Grinder grinder(String id, String name) =>
    Grinder(id: id, name: name, createdAt: created);
Shot shot(String id, String? grinderId) => Shot(
  id: id,
  beanId: 'b1',
  doseGrams: 18,
  yieldGrams: 36,
  timeSeconds: 28,
  createdAt: created,
  grinderId: grinderId,
);

void main() {
  final data = BrewData(
    grinders: [
      grinder('g1', 'moedor do trabalho'),
      grinder('g2', 'Kingrinder K6'),
    ],
    shots: [shot('s1', 'g2'), shot('s2', 'g2'), shot('s3', null)],
  );

  test('em ordem alfabética, sem diferenciar maiúsculas', () {
    expect(grindersByName(data).map((g) => g.id), ['g2', 'g1']);
  });

  test('conta as extrações de cada moedor', () {
    expect(shotsWithGrinder(data, 'g2'), 2);
    expect(shotsWithGrinder(data, 'g1'), 0);
  });

  group('nome', () {
    test('vazio ou só espaços', () {
      expect(checkGrinderName(data, '   '), GrinderNameProblem.empty);
    });

    test('repetido, sem diferenciar maiúsculas nem espaços nas pontas', () {
      expect(
        checkGrinderName(data, ' KINGRINDER k6 '),
        GrinderNameProblem.duplicate,
      );
    });

    test('ao renomear, manter o próprio nome não é repetido', () {
      expect(checkGrinderName(data, 'kingrinder K6', exceptId: 'g2'), isNull);
      expect(
        checkGrinderName(data, 'Moedor do trabalho', exceptId: 'g2'),
        GrinderNameProblem.duplicate,
      );
    });

    test('nome novo passa', () {
      expect(checkGrinderName(data, 'Comandante'), isNull);
    });
  });

  test('cria com o nome sem espaços; recusa nome inválido', () {
    final added = addGrinder(data, grinder('g3', 'Comandante'));

    expect(added.grinders.last.name, 'Comandante');
    expect(
      () => addGrinder(data, grinder('g3', 'kingrinder k6')),
      throwsArgumentError,
    );
  });

  test('renomeia só o moedor pedido', () {
    final renamed = renameGrinder(data, 'g1', '  Moedor de casa ');

    expect(renamed.grinders.map((g) => g.name), [
      'Moedor de casa',
      'Kingrinder K6',
    ]);
    expect(() => renameGrinder(data, 'g1', ''), throwsArgumentError);
  });

  test('apaga o moedor sem extrações', () {
    expect(deleteGrinder(data, 'g1').grinders.map((g) => g.id), ['g2']);
  });

  test('não apaga o moedor em uso', () {
    expect(
      () => deleteGrinder(data, 'g2'),
      throwsA(isA<GrinderInUse>().having((e) => e.shots, 'shots', 2)),
    );
    expect(const GrinderInUse(2).toString(), 'GrinderInUse(2)');
  });
}
