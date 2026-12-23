import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

/// O Mantiqueira (b1) de [shotsData], com um coado (s9) mais recente que
/// tudo.
BrewData withPourOver() {
  final base = shotsData();
  return base.copyWith(
    shots: [
      ...base.shots,
      Shot(
        id: 's9',
        beanId: 'b1',
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
      ),
    ],
  );
}

void main() {
  suggestionTests();
  tastingTests();

  group('o tempo (#62)', () {
    test('no espresso, obrigatório', () {
      expect(checkShot(const ShotDraft(doseGrams: 18, yieldGrams: 36)), {
        ShotFieldProblem.time,
      });
    });

    test('no coado, opcional; se vier, tem de valer', () {
      const pourOver = ShotDraft(
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
      );
      expect(checkShot(pourOver), isEmpty);
      expect(
        checkShot(
          const ShotDraft(
            method: BrewMethod.pourOver,
            doseGrams: 30,
            yieldGrams: 480,
            timeSeconds: 0,
          ),
        ),
        {ShotFieldProblem.time},
      );
    });
  });

  test('o coado não guarda o filtro do porta-filtro', () {
    final shot = applyDraft(
      Shot(
        id: 'x',
        beanId: 'b1',
        doseGrams: 0,
        yieldGrams: 0,
        createdAt: DateTime.utc(2026),
      ),
      const ShotDraft(
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        basketSize: BasketSize.oneCup,
        basketWall: BasketWall.singleWall,
      ),
    );

    expect(shot.method, BrewMethod.pourOver);
    expect(shot.timeSeconds, isNull);
    expect(shot.basketSize, isNull);
    expect(shot.basketWall, isNull);
    expect(shot.ratio, 16);
  });

  test('a última do grão em cada método', () {
    final data = withPourOver();

    expect(latestShot(data, 'b1', BrewMethod.pourOver)?.id, 's9');
    expect(latestShot(data, 'b1', BrewMethod.espresso)?.id, 's1');
    expect(latestShot(data, 'b2', BrewMethod.pourOver), isNull);
  });

  test('o rascunho guarda o método', () {
    final coado = shotById(withPourOver(), 's9')!;

    expect(ShotDraft.of(coado).method, BrewMethod.pourOver);
    expect(ShotDraft.prefilledFrom(coado).method, BrewMethod.pourOver);
  });

  group('referência por método', () {
    test('marcar a do coado não mexe na do espresso', () {
      final data = setReference(
        withPourOver(),
        'b1',
        BrewMethod.pourOver,
        's9',
      );
      final bean = beanById(data, 'b1')!;

      expect(bean.references, {
        BrewMethod.espresso: 's2',
        BrewMethod.pourOver: 's9',
      });
      expect(referenceShot(data, bean, BrewMethod.pourOver)?.id, 's9');
      expect(referenceShot(data, bean, BrewMethod.espresso)?.id, 's2');

      final cleared = setReference(data, 'b1', BrewMethod.pourOver, null);
      expect(beanById(cleared, 'b1')!.references, {BrewMethod.espresso: 's2'});
    });

    test('uma extração de outro método não vira a referência', () {
      expect(
        () => setReference(withPourOver(), 'b1', BrewMethod.espresso, 's9'),
        throwsArgumentError,
      );
      // Um mapa que aponta para o método errado não conta.
      final data = withPourOver();
      final wrong = beanById(
        data,
        'b1',
      )!.copyWith(references: {BrewMethod.pourOver: 's1'});
      expect(referenceShot(data, wrong, BrewMethod.pourOver), isNull);
    });

    test('apagar tira só a referência daquele método', () {
      final data = setReference(
        withPourOver(),
        'b1',
        BrewMethod.pourOver,
        's9',
      );

      expect(beanById(deleteShot(data, 's9'), 'b1')!.references, {
        BrewMethod.espresso: 's2',
      });
    });
  });

  test('peso restante: a dose do método da última extração', () {
    final data = updateBean(
      withPourOver(),
      'b1',
      (b) => b.copyWith(bagGrams: 250),
    );

    // A última é o coado de 30 g, sem referência de coado.
    final left = bagLeftOf(data, beanById(data, 'b1')!)!;
    expect(left.doseGrams, 30);
    expect(left.leftGrams, 250 - 18 - 18.5 - 18 - 30);
  });
}

void suggestionTests() {
  group('a sugestão do coado (#70)', () {
    test('vazio, ou os dois sem receita de antes: nada', () {
      expect(pourOverSuggestion(), isNull);
      expect(pourOverSuggestion(coffee: 30, water: 500), isNull);
      expect(pourOverSuggestion(coffee: 30, water: 480, baseRatio: 16), isNull);
    });

    test('ponto de partida, 1:16, nos dois sentidos', () {
      expect(pourOverSuggestion(coffee: 30), (
        field: PourOverField.water,
        grams: 480.0,
        keptRatio: null,
      ));
      expect(pourOverSuggestion(water: 500), (
        field: PourOverField.coffee,
        grams: 31.0,
        keptRatio: null,
      ));
    });

    test('preenchido: o outro campo segue o mexido, na proporção de antes', () {
      expect(
        pourOverSuggestion(
          coffee: 30,
          water: 300,
          baseRatio: 16,
          lastEdited: PourOverField.water,
        ),
        (field: PourOverField.coffee, grams: 19.0, keptRatio: 16.0),
      );
      // A água de 10 em 10: 22 × 16 = 352 → 350.
      expect(
        pourOverSuggestion(
          coffee: 22,
          water: 480,
          baseRatio: 16,
          lastEdited: PourOverField.coffee,
        ),
        (field: PourOverField.water, grams: 350.0, keptRatio: 16.0),
      );
      // Apagou a água: volta pela proporção de antes.
      expect(pourOverSuggestion(coffee: 25, baseRatio: 16), (
        field: PourOverField.water,
        grams: 400.0,
        keptRatio: 16.0,
      ));
    });

    test('quando já bate, sem sugestão', () {
      expect(
        pourOverSuggestion(
          coffee: 19,
          water: 300,
          baseRatio: 16,
          lastEdited: PourOverField.water,
        ),
        isNull,
      );
    });
  });
}

void tastingTests() {
  group('degustação (#75)', () {
    final tasted = shotById(withPourOver(), 's9')!.copyWith(
      flavors: ['berry', 'cocoa'],
      acidity: TasteLevel.high,
      sweetness: TasteLevel.low,
      bitterness: TasteLevel.medium,
      body: TasteLevel.high,
    );

    test('vai e volta do JSON; um nível desconhecido vira nulo', () {
      expect(Shot.fromJson(tasted.toJson()), tasted);
      final json = tasted.toJson()..['acidity'] = 'extreme';
      expect(Shot.fromJson(json).acidity, isNull);
      expect(Shot.fromJson(json).flavors, ['berry', 'cocoa']);
    });

    test('o preparo não mexe na avaliação; a avaliação, no preparo (#88)', () {
      // Editar o preparo deixa a avaliação como estava.
      final rebrewed = applyDraft(
        tasted,
        ShotDraft.of(tasted.copyWith(doseGrams: 31)),
      );
      expect(rebrewed.doseGrams, 31);
      expect(rebrewed.flavors, ['berry', 'cocoa']);
      expect(rebrewed.body, TasteLevel.high);

      final edit = TastingDraft.of(tasted);
      expect(edit.flavors, ['berry', 'cocoa']);
      expect(applyTasting(tasted, edit), tasted);
      final cleared = applyTasting(tasted, const TastingDraft(notes: '  '));
      expect(cleared.flavors, isEmpty);
      expect(cleared.notes, isNull);
      expect(cleared.doseGrams, tasted.doseGrams);
    });

    test(
      'avaliada: nota ou degustação; o comentário não conta (#88, #142)',
      () {
        final bare = tasted.copyWith(
          flavors: [],
          acidity: null,
          sweetness: null,
          bitterness: null,
          body: null,
          rating: null,
          notes: null,
        );
        expect(isTasted(bare), isFalse);
        expect(isTasted(bare.copyWith(rating: 3)), isTrue);
        expect(isTasted(bare.copyWith(notes: 'ok')), isFalse);
        expect(isTasted(bare.copyWith(flavors: ['berry'])), isTrue);
        expect(isTasted(bare.copyWith(body: TasteLevel.low)), isTrue);
        expect(isTasted(tasted), isTrue);
      },
    );

    test('salvar a avaliação só muda aquela extração', () {
      final data = withPourOver();
      final next = tasteShot(data, 's9', const TastingDraft(rating: 4));
      expect(shotById(next, 's9')!.rating, 4);
      expect(next.shots.length, data.shots.length);
      for (final shot in next.shots.where((s) => s.id != 's9')) {
        expect(shot, shotById(data, shot.id));
      }
    });

    test('o grão guarda as notas do pacote', () {
      final bean = beanById(
        withPourOver(),
        'b1',
      )!.copyWith(packNotes: ['milkChocolate', 'caramel']);
      expect(BeanDraft.of(bean).packNotes, ['milkChocolate', 'caramel']);
      expect(BeanDraft.of(bean).applyTo(bean), bean);
      expect(bean.copyWith(packNotes: []).toJson()['packNotes'], isEmpty);
    });
  });
}
