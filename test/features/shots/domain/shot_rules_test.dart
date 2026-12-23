import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  final data = shotsData();

  group('rascunho', () {
    test('dose, rendimento e tempo obrigatórios e maiores que zero', () {
      expect(checkShot(const ShotDraft()), {
        ShotFieldProblem.dose,
        ShotFieldProblem.yield,
        ShotFieldProblem.time,
      });
      expect(
        checkShot(
          const ShotDraft(doseGrams: 0, yieldGrams: 36, timeSeconds: 28),
        ),
        {ShotFieldProblem.dose},
      );
      expect(
        checkShot(
          const ShotDraft(doseGrams: 18, yieldGrams: 36, timeSeconds: 28),
        ),
        isEmpty,
      );
    });

    test('temperatura, se houver, entre 70 e 100 °C', () {
      ShotDraft at(int t) => ShotDraft(
        doseGrams: 18,
        yieldGrams: 36,
        timeSeconds: 28,
        temperatureC: t,
      );

      expect(checkShot(at(69)), {ShotFieldProblem.temperature});
      expect(checkShot(at(101)), {ShotFieldProblem.temperature});
      expect(checkShot(at(70)), isEmpty);
      expect(checkShot(at(100)), isEmpty);
    });

    test('a proporção só com dose e rendimento válidos', () {
      expect(const ShotDraft(doseGrams: 18, yieldGrams: 36).ratio, 2);
      expect(const ShotDraft(doseGrams: 18).ratio, isNull);
      expect(const ShotDraft(doseGrams: 0, yieldGrams: 36).ratio, isNull);
      expect(const ShotDraft(doseGrams: 18, yieldGrams: 0).ratio, isNull);
    });

    test(
      'a partir da última: copia a receita, não a nota nem o comentário',
      () {
        final draft = ShotDraft.prefilledFrom(
          data.shots.first.copyWith(
            basketSize: BasketSize.twoCups,
            basketWall: BasketWall.doubleWall,
          ),
        );

        expect(draft.doseGrams, 18);
        // O tempo é resultado: não é copiado (#28).
        expect(draft.timeSeconds, isNull);
        expect(draft.grinderId, 'g1');
        expect(draft.grindSetting, '12');
        expect(draft.temperatureC, 93);
        // O filtro vem junto, como o moedor (#33).
        expect(draft.basketSize, BasketSize.twoCups);
        expect(draft.basketWall, BasketWall.doubleWall);
      },
    );

    test('para editar: todos os campos', () {
      final shot = data.shots.first;

      expect(applyDraft(shot, ShotDraft.of(shot)), shot);
    });

    test('aplica sem espaços nas pontas; vazio vira nulo', () {
      final shot = applyDraft(
        data.shots.first,
        const ShotDraft(
          doseGrams: 18.2,
          yieldGrams: 36,
          timeSeconds: 27,
          grindSetting: '  ',
          notes: '  ',
        ),
      );

      expect(shot.doseGrams, 18.2);
      expect(shot.grindSetting, isNull);
      expect(shot.grinderId, isNull);
      // O comentário vem do preparo (#142); a nota fica como estava (#88).
      expect(shot.notes, isNull);
      expect(shot.rating, data.shots.first.rating);
      expect(
        applyDraft(
          shot,
          const ShotDraft(
            doseGrams: 18,
            yieldGrams: 36,
            timeSeconds: 27,
            notes: ' Aguado ',
          ),
        ).notes,
        'Aguado',
      );
      // Editando, o comentário que já existia aparece no rascunho.
      expect(ShotDraft.of(data.shots.first).notes, data.shots.first.notes);
    });
  });

  test('lê números com vírgula ou ponto', () {
    expect(parseDecimal('18,5'), 18.5);
    expect(parseDecimal(' 18.5 '), 18.5);
    expect(parseDecimal(''), isNull);
    expect(parseDecimal('abc'), isNull);
  });

  test('arredonda ao décimo de grama', () {
    expect(roundGrams(18.1 + gramsStep), 18.2);
    expect(roundGrams(0.30000000000000004), 0.3);
  });

  test('extrações do grão, da mais recente para a mais antiga', () {
    expect(shotsOfBeanNewestFirst(data, 'b1').map((s) => s.id), [
      's1',
      's2',
      's3',
    ]);
    expect(shotsOfBeanNewestFirst(data, 'b2'), isEmpty);
    expect(shotById(data, 's2')?.timeSeconds, 24);
    expect(shotById(data, 'nada'), isNull);
  });

  group('moedor de uma extração nova', () {
    test('o da extração mais recente de qualquer grão', () {
      expect(defaultGrinderId(data), 'g1');
    });

    test('ignora extrações sem moedor', () {
      final noGrinder = data.copyWith(
        shots: [
          ...data.shots,
          data.shots.first.copyWith(
            id: 's9',
            grinderId: null,
            createdAt: DateTime.utc(2026, 11, 29),
          ),
        ],
      );

      expect(defaultGrinderId(noGrinder), 'g1');
    });

    test('sem extração com moedor, o primeiro em ordem alfabética', () {
      expect(defaultGrinderId(data.copyWith(shots: const [])), 'g2');
    });

    test('sem moedor nenhum, nenhum', () {
      expect(defaultGrinderId(const BrewData()), isNull);
    });

    test('procura o moedor pelo id', () {
      expect(grinderById(data, 'g2')?.name, 'Comandante');
      expect(grinderById(data, null), isNull);
    });
  });

  test('cria e edita', () {
    final shot = Shot(
      id: 's4',
      beanId: 'b2',
      doseGrams: 18,
      yieldGrams: 36,
      timeSeconds: 28,
      createdAt: today,
    );
    final added = addShot(data, shot);
    expect(shotById(added, 's4'), shot);

    final updated = updateShot(
      added,
      's4',
      const ShotDraft(doseGrams: 19, yieldGrams: 40, timeSeconds: 30),
    );
    expect(shotById(updated, 's4')?.doseGrams, 19);
    expect(shotById(updated, 's1'), data.shots.first);
  });

  test('apagar a referência deixa o grão sem referência', () {
    final deleted = deleteShot(data, 's2');

    expect(shotById(deleted, 's2'), isNull);
    expect(deleted.beans.first.references, isEmpty);
    // Apagar outra extração não mexe na referência.
    expect(deleteShot(data, 's1').beans.first.references, {
      BrewMethod.espresso: 's2',
    });
  });

  group('com quem o cartão se compara (#87)', () {
    final data = shotsData();
    Shot shot(String id) => shotById(data, id)!;

    test('com referência: a referência; a própria referência, nada', () {
      expect(setupBase(data, shot('s1'))?.id, 's2');
      expect(setupBase(data, shot('s3'))?.id, 's2');
      expect(setupBase(data, shot('s2')), isNull);
    });

    test('sem referência: a anterior do mesmo método; a primeira, nada', () {
      final bare = data.copyWith(
        beans: [for (final b in data.beans) b.copyWith(references: {})],
      );
      expect(setupBase(bare, shot('s1'))?.id, 's2');
      expect(setupBase(bare, shot('s2'))?.id, 's3');
      expect(setupBase(bare, shot('s3')), isNull);
      // O coado não se compara com o espresso.
      final coado = shot('s2').copyWith(method: BrewMethod.pourOver);
      final mixed = bare.copyWith(
        shots: [
          for (final s in bare.shots)
            if (s.id == 's2') coado else s,
        ],
      );
      expect(setupBase(mixed, shot('s1'))?.id, 's3');
      expect(setupBase(mixed, coado), isNull);
    });

    test('referência que sumiu, ou grão que sumiu: a anterior', () {
      final gone = data.copyWith(
        shots: [
          for (final s in data.shots)
            if (s.id != 's2') s,
        ],
      );
      expect(setupBase(gone, shot('s1'))?.id, 's3');
      final orphan = data.copyWith(beans: []);
      expect(setupBase(orphan, shot('s1'))?.id, 's2');
    });
  });

  group('bebida com leite (#94)', () {
    const espresso = ShotDraft(doseGrams: 15, yieldGrams: 30, timeSeconds: 27);
    const cappuccino = ShotDraft(
      doseGrams: 15,
      yieldGrams: 30,
      timeSeconds: 27,
      drink: Drink.cappuccino,
      milkId: 'm1',
      milkAmount: 125,
      milkUnit: MilkUnit.g,
      foam: Foam.thick,
    );
    final base = Shot(
      id: 's',
      beanId: 'b1',
      doseGrams: 0,
      yieldGrams: 0,
      createdAt: fixtureDate,
    );

    test('o leite é opcional; se vier, maior que zero', () {
      expect(checkShot(cappuccino), isEmpty);
      expect(
        checkShot(
          const ShotDraft(
            doseGrams: 15,
            yieldGrams: 30,
            timeSeconds: 27,
            drink: Drink.latte,
          ),
        ),
        isEmpty,
      );
      expect(
        checkShot(
          const ShotDraft(
            doseGrams: 15,
            yieldGrams: 30,
            timeSeconds: 27,
            drink: Drink.latte,
            milkAmount: 0,
          ),
        ),
        {ShotFieldProblem.milk},
      );
      // Sem bebida, o leite digitado não conta.
      expect(
        checkShot(
          const ShotDraft(
            doseGrams: 15,
            yieldGrams: 30,
            timeSeconds: 27,
            milkAmount: 0,
          ),
        ),
        isEmpty,
      );
    });

    test('salva a bebida; sem bebida ou no coado, sem leite', () {
      final saved = applyDraft(base, cappuccino);
      expect(saved.drink, Drink.cappuccino);
      expect(saved.milkId, 'm1');
      expect(saved.milkAmount, 125);
      expect(saved.milkUnit, MilkUnit.g);
      expect(saved.foam, Foam.thick);

      final plain = applyDraft(saved, espresso);
      expect(plain.drink, isNull);
      expect(plain.milkAmount, isNull);
      expect(plain.foam, isNull);

      final pourOver = applyDraft(
        base,
        const ShotDraft(
          method: BrewMethod.pourOver,
          doseGrams: 30,
          yieldGrams: 480,
          drink: Drink.latte,
          milkAmount: 200,
        ),
      );
      expect(pourOver.drink, isNull);
      expect(pourOver.milkAmount, isNull);
    });

    test('o estilo é só do espresso; o normal fica vazio (#131)', () {
      const lungo = ShotDraft(
        doseGrams: 18,
        yieldGrams: 50,
        timeSeconds: 38,
        style: EspressoStyle.lungo,
      );
      final saved = applyDraft(base, lungo);
      expect(saved.style, EspressoStyle.lungo);
      expect(ShotDraft.prefilledFrom(saved).style, EspressoStyle.lungo);
      expect(ShotDraft.of(saved).style, EspressoStyle.lungo);

      expect(applyDraft(saved, espresso).style, isNull);
      final pourOver = applyDraft(
        saved,
        const ShotDraft(
          method: BrewMethod.pourOver,
          doseGrams: 30,
          yieldGrams: 480,
          style: EspressoStyle.lungo,
        ),
      );
      expect(pourOver.style, isNull);
    });

    test('bebida com água: a água, sem leite; com leite, sem água (#132)', () {
      const americano = ShotDraft(
        doseGrams: 18,
        yieldGrams: 36,
        timeSeconds: 28,
        drink: Drink.americano,
        waterMl: 120,
        milkId: 'm1',
        milkAmount: 100,
        milkUnit: MilkUnit.ml,
        foam: Foam.thin,
      );
      final saved = applyDraft(base, americano);
      expect(saved.waterMl, 120);
      expect(saved.milkId, isNull);
      expect(saved.milkAmount, isNull);
      expect(saved.milkUnit, isNull);
      expect(saved.foam, isNull);
      expect(ShotDraft.prefilledFrom(saved).waterMl, 120);

      final latte = applyDraft(saved, cappuccino);
      expect(latte.waterMl, isNull);

      expect(checkShot(americano), isEmpty);
      expect(
        checkShot(
          const ShotDraft(
            doseGrams: 18,
            yieldGrams: 36,
            timeSeconds: 28,
            drink: Drink.espressoTonic,
            waterMl: 0,
          ),
        ),
        {ShotFieldProblem.water},
      );
      // Sem água ou sem leite: tudo bem, os dois são opcionais.
      expect(
        checkShot(
          const ShotDraft(
            doseGrams: 18,
            yieldGrams: 36,
            timeSeconds: 28,
            drink: Drink.longBlack,
            milkAmount: 0,
          ),
        ),
        isEmpty,
      );
    });

    test('as faixas de água (#132)', () {
      expect(waterRangeMl(Drink.longBlack), (min: 60, max: 100));
      expect(waterRangeMl(Drink.americano), (min: 100, max: 150));
      expect(waterRangeMl(Drink.latte), isNull);
      expect(milkRangeMl(Drink.americano), isNull);
    });

    test('editar e repetir trazem a bebida', () {
      final saved = applyDraft(base, cappuccino);
      for (final draft in [
        ShotDraft.of(saved),
        ShotDraft.prefilledFrom(saved),
      ]) {
        expect(draft.drink, Drink.cappuccino);
        expect(draft.milkId, 'm1');
        expect(draft.milkAmount, 125);
        expect(draft.milkUnit, MilkUnit.g);
        expect(draft.foam, Foam.thick);
      }
    });

    test('a faixa de leite de cada bebida, em ml ou em g', () {
      expect(milkRange(Drink.cappuccino, MilkUnit.ml), (min: 100, max: 150));
      expect(milkRange(Drink.cappuccino, MilkUnit.g), (min: 105, max: 155));
      expect(milkRange(Drink.macchiato, MilkUnit.ml), (min: 15, max: 30));
      expect(milkRange(Drink.cortado, MilkUnit.ml), (min: 30, max: 60));
      expect(milkRange(Drink.flatWhite, MilkUnit.g), (min: 105, max: 135));
      expect(milkRange(Drink.latte, MilkUnit.g), (min: 185, max: 260));
      expect(milkRange(Drink.other, MilkUnit.g), isNull);
    });

    test('a unidade padrão é a da última bebida; sem nenhuma, ml', () {
      expect(defaultMilkUnit(data), MilkUnit.ml);
      final shots = [
        base.copyWith(
          id: 'a',
          drink: Drink.latte,
          milkUnit: MilkUnit.ml,
          createdAt: DateTime.utc(2026, 11, 30),
        ),
        base.copyWith(
          id: 'b',
          drink: Drink.cappuccino,
          milkUnit: MilkUnit.g,
          createdAt: DateTime.utc(2026, 12, 2),
        ),
        // Mais nova, mas sem bebida: não conta.
        base.copyWith(id: 'c', createdAt: DateTime.utc(2026, 12, 3)),
      ];
      expect(defaultMilkUnit(BrewData(shots: shots)), MilkUnit.g);
      expect(
        defaultMilkUnit(BrewData(shots: shots.reversed.skip(1).toList())),
        MilkUnit.g,
      );
      expect(defaultMilkUnit(BrewData(shots: [shots.first])), MilkUnit.ml);
    });
  });

  group('comparar (#95)', () {
    test('as outras do grão e método: a referência primeiro', () {
      final s3 = shotById(data, 's3')!;
      // s2 é a referência; depois, da mais recente para a mais antiga.
      expect(compareCandidates(data, s3).map((s) => s.id), ['s2', 's1']);
      expect(compareCandidates(data, shotById(data, 's2')!).map((s) => s.id), [
        's1',
        's3',
      ]);
      final alone = data.copyWith(shots: [shotById(data, 's1')!]);
      expect(compareCandidates(alone, alone.shots.single), isEmpty);
      // Sem o grão (apagado), sem referência.
      final orphan = data.copyWith(beans: const []);
      expect(
        compareCandidates(orphan, shotById(data, 's3')!).map((s) => s.id),
        ['s1', 's2'],
      );
    });

    test('a anterior do mesmo método', () {
      expect(previousShot(data, shotById(data, 's1')!)?.id, 's2');
      expect(previousShot(data, shotById(data, 's3')!), isNull);
    });
  });
}
