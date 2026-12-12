import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  final data = milkData();

  test('em ordem alfabética, sem diferenciar maiúsculas', () {
    final lower = data.copyWith(
      milks: [
        ...data.milks,
        Milk(id: 'm3', name: 'aveia', createdAt: fixtureDate),
      ],
    );
    expect(milksByName(lower).map((m) => m.id), ['m3', 'm1', 'm2']);
  });

  test('acha pelo id; o apagado ou ausente é null', () {
    expect(milkById(data, 'm2')?.name, 'Piracanjuba zero lactose');
    expect(milkById(data, 'm9'), isNull);
    expect(milkById(data, null), isNull);
  });

  test('conta as extrações com o leite', () {
    expect(shotsWithMilk(data, 'm1'), 2);
    expect(shotsWithMilk(data, 'm2'), 0);
  });

  test('nome vazio ou repetido é recusado; o próprio leite não conta', () {
    expect(checkMilkName(data, '  '), MilkNameProblem.empty);
    expect(checkMilkName(data, 'italac INTEGRAL'), MilkNameProblem.duplicate);
    expect(checkMilkName(data, 'Italac integral', exceptId: 'm1'), isNull);
    expect(checkMilkName(data, 'Aveia'), isNull);
  });

  test('cria e edita nome e tipo', () {
    final added = addMilk(
      const BrewData(),
      Milk(id: 'm1', name: 'Aveia', createdAt: fixtureDate),
    );
    expect(added.milks.single.name, 'Aveia');

    final edited = editMilk(added, 'm1', (
      name: ' Aveia barista ',
      kind: MilkKind.plant,
      lactoseFree: true,
    ));
    expect(edited.milks.single.name, 'Aveia barista');
    expect(edited.milks.single.kind, MilkKind.plant);
    // O vegetal não tem lactose: o "sem lactose" não vale nele (#118).
    expect(edited.milks.single.lactoseFree, isFalse);
    final whole = editMilk(edited, 'm1', (
      name: 'Ninho',
      kind: MilkKind.whole,
      lactoseFree: true,
    ));
    expect(whole.milks.single.lactoseFree, isTrue);
    expect(
      () => editMilk(data, 'm2', (
        name: 'Italac integral',
        kind: null,
        lactoseFree: false,
      )),
      throwsArgumentError,
    );
    expect(
      () => addMilk(data, Milk(id: 'x', name: '', createdAt: fixtureDate)),
      throwsArgumentError,
    );
  });

  test('apagar em uso é permitido; as extrações mantêm o id', () {
    final after = deleteMilk(data, 'm1');

    expect(after.milks.map((m) => m.id), ['m2']);
    expect(after.shots.every((s) => s.milkId == 'm1'), isTrue);
    expect(milkById(after, after.shots.first.milkId), isNull);
  });
}
