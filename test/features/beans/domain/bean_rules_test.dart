import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  final data = beansData();

  test('abertos: o usado mais recentemente no topo', () {
    expect(activeBeans(data).map((b) => b.id), ['b2', 'b1', 'b3']);
  });

  test('arquivados à parte', () {
    expect(archivedBeans(data).map((b) => b.id), ['b4']);
  });

  test('último uso: a extração mais recente, ou o cadastro', () {
    final mantiqueira = beanById(data, 'b1')!;
    final sitio = beanById(data, 'b3')!;

    expect(lastUsed(data, mantiqueira), DateTime.utc(2026, 11, 21));
    expect(lastUsed(data, sitio), DateTime.utc(2026, 11));
    expect(beanById(data, 'nada'), isNull);
  });

  test('conta as extrações do grão', () {
    expect(shotsOfBean(data, 'b1'), 1);
    expect(shotsOfBean(data, 'b3'), 0);
  });

  test('dias de calendário desde a torra, sem depender da hora', () {
    expect(daysSince(DateTime(2026, 11, 20), today), 8);
    expect(daysSince(DateTime(2026, 11, 27, 23), DateTime(2026, 11, 28, 1)), 1);
    expect(daysSince(DateTime(2026, 11, 28), today), 0);
  });

  group('torrefações', () {
    test('as já digitadas, sem repetir e em ordem', () {
      final more = addBean(
        data,
        Bean(
          id: 'b5',
          roaster: 'torrefação exemplo',
          name: 'X',
          createdAt: today,
        ),
      );

      expect(knownRoasters(more), ['Outra Torrefação', 'Torrefação Exemplo']);
    });

    test('sugere as que contêm o texto, menos a já escrita', () {
      expect(roasterSuggestions(data, 'torre'), [
        'Outra Torrefação',
        'Torrefação Exemplo',
      ]);
      expect(roasterSuggestions(data, 'OUTRA'), ['Outra Torrefação']);
      expect(roasterSuggestions(data, 'outra torrefação'), isEmpty);
      expect(roasterSuggestions(data, '  '), isEmpty);
    });
  });

  group('rascunho', () {
    test('torrefação e nome obrigatórios', () {
      expect(checkBean(const BeanDraft(roaster: ' ', name: ''), today), {
        BeanFieldProblem.roasterEmpty,
        BeanFieldProblem.nameEmpty,
      });
      expect(
        checkBean(const BeanDraft(roaster: 'X', name: 'Y'), today),
        isEmpty,
      );
    });

    test('data de abertura no futuro é recusada', () {
      expect(
        checkBean(
          BeanDraft(
            roaster: 'X',
            name: 'Y',
            openedDate: DateTime(2026, 11, 29),
          ),
          today,
        ),
        {BeanFieldProblem.openedDateInFuture},
      );
    });

    test('data de torra no futuro é recusada; hoje passa', () {
      expect(
        checkBean(
          BeanDraft(roaster: 'X', name: 'Y', roastDate: DateTime(2026, 11, 29)),
          today,
        ),
        {BeanFieldProblem.roastDateInFuture},
      );
      expect(
        checkBean(
          BeanDraft(roaster: 'X', name: 'Y', roastDate: DateTime(2026, 11, 28)),
          today,
        ),
        isEmpty,
      );
    });

    test('aplica sem espaços nas pontas; vazio vira nulo', () {
      final bean = Bean(id: 'b', roaster: '', name: '', createdAt: today);
      final applied = const BeanDraft(
        roaster: ' Torrefação ',
        name: ' Café ',
        origin: '  ',
        variety: ' Bourbon ',
        process: CoffeeProcess.honey,
      ).applyTo(bean);

      expect(applied.roaster, 'Torrefação');
      expect(applied.name, 'Café');
      expect(applied.origin, isNull);
      expect(applied.variety, 'Bourbon');
      expect(applied.notes, isNull);
      expect(applied.process, CoffeeProcess.honey);
    });

    test('o rascunho de um grão existente tem os campos dele', () {
      final bean = beanById(data, 'b1')!;

      expect(BeanDraft.of(bean).bagGrams, '250');
      expect(BeanDraft.of(bean).applyTo(bean), bean);
      final half = bean.copyWith(bagGrams: 340.5);
      expect(BeanDraft.of(half).bagGrams, '340.5');
      expect(BeanDraft.of(half).applyTo(half), half);
    });

    test('peso do pacote: vazio passa; zero ou texto é recusado', () {
      Set<BeanFieldProblem> check(String bag) =>
          checkBean(BeanDraft(roaster: 'R', name: 'N', bagGrams: bag), today);

      expect(check(''), isEmpty);
      expect(check('  '), isEmpty);
      expect(check('250,5'), isEmpty);
      expect(check('0'), {BeanFieldProblem.bagGramsInvalid});
      expect(check('abc'), {BeanFieldProblem.bagGramsInvalid});
      expect(
        const BeanDraft(
          roaster: 'R',
          name: 'N',
          bagGrams: '250,55',
        ).applyTo(beanById(data, 'b3')!).bagGrams,
        250.6,
      );
      expect(
        const BeanDraft(
          roaster: 'R',
          name: 'N',
        ).applyTo(beanById(data, 'b1')!).bagGrams,
        isNull,
      );
    });
  });

  test('atualiza só o grão pedido', () {
    final updated = updateBean(
      data,
      'b1',
      (bean) => bean.copyWith(archived: true),
    );

    expect(archivedBeans(updated).map((b) => b.id), containsAll(['b1', 'b4']));
    expect(activeBeans(updated).map((b) => b.id), ['b2', 'b3']);
    expect(
      addBean(const BrewData(), beanById(data, 'b1')!).beans,
      hasLength(1),
    );
  });

  group('novo pacote (#106)', () {
    final mantiqueira = beanById(data, 'b1')!;

    test('copia o que é do café; datas e anotações vêm vazias', () {
      final draft = BeanDraft.newPackOf(
        mantiqueira.copyWith(
          roastLevel: RoastLevel.medium,
          ground: true,
          packNotes: const ['chocolate'],
        ),
      );

      expect(draft.roaster, 'Torrefação Exemplo');
      expect(draft.name, 'Mantiqueira');
      expect(draft.origin, 'Sul de Minas');
      expect(draft.process, CoffeeProcess.natural);
      expect(draft.variety, 'Catuaí Amarelo');
      expect(draft.roastLevel, RoastLevel.medium);
      expect(draft.ground, isTrue);
      expect(draft.packNotes, ['chocolate']);
      expect(draft.bagGrams, '250');
      expect(draft.roastDate, isNull);
      expect(draft.openedDate, isNull);
      expect(draft.notes, isNull);
      expect(BeanDraft.newPackOf(beanById(data, 'b3')!).bagGrams, isNull);
    });

    test('aberto em: a abertura ou, sem ela, o cadastro', () {
      expect(packOpenedOn(mantiqueira), DateTime(2026, 11, 25));
      final b2 = beanById(data, 'b2')!;
      expect(packOpenedOn(b2), b2.createdAt.toLocal());
    });

    test('o pacote anterior: o grão de onde veio, se ainda existe', () {
      final novo = Bean(
        id: 'b9',
        roaster: 'Torrefação Exemplo',
        name: 'Mantiqueira',
        createdAt: fixtureDate,
        previousBeanId: 'b1',
      );
      expect(previousPack(data, novo)?.id, 'b1');
      expect(previousPack(data, novo.copyWith(previousBeanId: 'x')), isNull);
      expect(previousPack(data, mantiqueira), isNull);
    });

    test('a receita de partida: a referência, senão a última do método', () {
      final shots = shotsData();
      final novo = Bean(
        id: 'b9',
        roaster: 'Torrefação Exemplo',
        name: 'Mantiqueira',
        createdAt: fixtureDate,
        previousBeanId: 'b1',
      );
      // A referência do Mantiqueira (s2), não a última (s1).
      expect(previousPackSource(shots, novo, BrewMethod.espresso)?.id, 's2');
      final noRef = updateBean(
        shots,
        'b1',
        (b) => b.copyWith(references: const {}),
      );
      expect(previousPackSource(noRef, novo, BrewMethod.espresso)?.id, 's1');
      expect(previousPackSource(shots, novo, BrewMethod.pourOver), isNull);
      expect(
        previousPackSource(
          shots,
          novo.copyWith(previousBeanId: null),
          BrewMethod.espresso,
        ),
        isNull,
      );
    });

    test('criar o novo pacote arquiva o anterior, se pedido', () {
      final novo = Bean(
        id: 'b9',
        roaster: 'Torrefação Exemplo',
        name: 'Mantiqueira',
        createdAt: fixtureDate,
        previousBeanId: 'b1',
      );
      final archived = addBean(data, novo, archivePrevious: true);
      expect(beanById(archived, 'b1')!.archived, isTrue);
      expect(beanById(archived, 'b9'), isNotNull);
      final kept = addBean(data, novo);
      expect(beanById(kept, 'b1')!.archived, isFalse);
      // Sem pacote anterior, não há o que arquivar.
      final plain = addBean(
        data,
        novo.copyWith(previousBeanId: null),
        archivePrevious: true,
      );
      expect(plain.beans.where((b) => b.archived).map((b) => b.id), ['b4']);
    });
  });

  group('variedade no nome (#111)', () {
    Bean bean(String name, String? variety) => Bean(
      id: 'x',
      roaster: 'Orfeu',
      name: name,
      createdAt: fixtureDate,
      variety: variety,
    );

    test('o nome seguido da variedade', () {
      expect(shownVariety(bean('Varietais', ' Acauã ')), 'Acauã');
      expect(beanTitle(bean('Varietais', 'Acauã')), 'Varietais Acauã');
    });

    test('sem variedade, ou igual ao nome: só o nome (#23)', () {
      for (final variety in [null, '', '  ', 'catucaí', ' Catucaí ']) {
        expect(shownVariety(bean('Catucaí', variety)), isNull);
        expect(beanTitle(bean('Catucaí', variety)), 'Catucaí');
      }
    });
  });

  group('a origem nos fatos (#127)', () {
    Bean bean(String name, String? origin) => Bean(
      id: 'x',
      roaster: '3 Corações',
      name: name,
      createdAt: fixtureDate,
      origin: origin,
    );

    test('fora do nome, a origem aparece', () {
      expect(
        shownOrigin(bean('Gourmet Dark Roast', ' Sul de Minas ')),
        'Sul de Minas',
      );
    });

    test('já no nome, ou em branco: nada', () {
      for (final origin in [null, '', '  ', 'Sul de Minas', ' sul de minas ']) {
        expect(shownOrigin(bean('Gourmet Sul de Minas', origin)), isNull);
      }
    });
  });
}
