import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
    await initializeDateFormatting('en');
  });

  test('gramas e proporção com uma casa, no formato do idioma', () {
    expect(formatGrams(ptText, 18), '18,0');
    expect(formatGrams(enText, 18.5), '18.5');
    expect(formatRatio(ptText, 2), '1:2,0');
    expect(formatRatio(enText, 2.111), '1:2.1');
  });

  test('quando: hoje, ontem ou o dia', () {
    expect(
      shotWhen(ptText, DateTime(2026, 11, 28, 9, 5), today),
      'hoje, 09:05',
    );
    expect(
      shotWhen(ptText, DateTime(2026, 11, 27, 9, 10), today),
      'ontem, 09:10',
    );
    expect(
      shotWhen(ptText, DateTime(2026, 11, 25, 8, 40), today),
      '25/11, 08:40',
    );
    expect(
      shotWhen(enText, DateTime(2026, 11, 25, 8, 40), today),
      '11/25, 08:40',
    );
  });

  group('como foi feita (#33)', () {
    final data = shotsData();
    final s1 = data.shots.first;

    test('moedor e filtro', () {
      expect(
        shotSetup(
          ptText,
          data,
          s1.copyWith(
            basketSize: BasketSize.oneCup,
            basketWall: BasketWall.singleWall,
          ),
        ),
        'Kingrinder K6 na 12 · 1 xícara, parede simples',
      );
      expect(
        shotSetup(
          enText,
          data,
          s1.copyWith(
            basketSize: BasketSize.twoCups,
            basketWall: BasketWall.doubleWall,
          ),
        ),
        'Kingrinder K6 at 12 · 2 cups, double wall',
      );
    });

    test('só uma parte do filtro, ou nada', () {
      final bare = s1.copyWith(grinderId: null, grindSetting: null);

      expect(
        shotSetup(
          ptText,
          data,
          bare.copyWith(basketWall: BasketWall.doubleWall),
        ),
        'parede dupla',
      );
      expect(
        shotSetup(ptText, data, bare.copyWith(basketSize: BasketSize.twoCups)),
        '2 xícaras',
      );
      expect(shotSetup(ptText, data, bare), isNull);
    });

    test('os rótulos dos botões', () {
      expect(basketWallLabel(ptText, BasketWall.singleWall), 'Parede simples');
      expect(basketWallLabel(enText, BasketWall.doubleWall), 'Double wall');
      expect(basketSizeLabel(enText, BasketSize.oneCup), '1 cup');
    });
  });

  group('coado (#63)', () {
    test('o tempo em m:ss, nos dois sentidos', () {
      expect(formatMinSec(225), '3:45');
      expect(formatMinSec(60), '1:00');
      expect(parseMinSec(''), isNull);
      expect(parseMinSec(' 3:45 '), 225);
      expect(parseMinSec('4'), 240);
      expect(parseMinSec('3:75'), 0);
      expect(parseMinSec('abc'), 0);
    });

    test('a receita, com e sem o tempo', () {
      final coado = Shot(
        id: 'c',
        beanId: 'b1',
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        createdAt: DateTime.utc(2026),
      );

      expect(shotRecipeText(ptText, coado), '30 g → 480 g');
      expect(
        shotRecipeText(ptText, coado.copyWith(timeSeconds: 225)),
        '30 g → 480 g · 3:45',
      );
      expect(referenceRecipe(ptText, coado), '30 g → 480 g');
      expect(
        referenceRecipe(enText, coado.copyWith(timeSeconds: 225)),
        '30 g → 480 g in 3:45',
      );
      expect(methodLabel(enText, BrewMethod.pourOver), 'Pour-over');
    });
  });

  test('o que mudou em relação à base (#87)', () {
    final data = shotsData();
    final base = shotById(data, 's2')!;
    final s1 = shotById(data, 's1')!;
    expect(
      shotSetupChanges(ptText, data, s1, base),
      'Kingrinder K6 · Regulagem 12 · 93 °C',
    );
    expect(shotSetupChanges(ptText, data, base, base), isNull);
    // Sem moedor é mudança; um campo vazio, não.
    expect(
      shotSetupChanges(ptText, data, shotById(data, 's3')!, base),
      'Sem moedor · Regulagem 11',
    );
    expect(
      shotSetupChanges(ptText, data, s1.copyWith(temperatureC: null), s1),
      isNull,
    );
    expect(
      shotSetupChanges(
        enText,
        data,
        base.copyWith(
          basketSize: BasketSize.twoCups,
          basketWall: BasketWall.doubleWall,
        ),
        base,
      ),
      '2 cups · Double wall',
    );
  });

  test('a bebida com leite: nomes, quantidade, dica e marca (#94)', () {
    expect(Drink.values.map((d) => drinkLabel(enText, d)), [
      'Macchiato',
      'Cortado',
      'Flat white',
      'Cappuccino',
      'Latte',
      'Americano',
      'Long black',
      'Iced americano',
      'Espresso tonic',
      'Other',
    ]);
    expect(Foam.values.map((f) => foamLabel(enText, f)), [
      'Thin',
      'Creamy',
      'Tall',
    ]);
    expect(formatMilk(ptText, 125, MilkUnit.g), '125 g');
    expect(formatMilk(ptText, 120.5, null), '120,5 ml');
    expect(
      drinkHint(ptText, Drink.cappuccino, MilkUnit.g),
      ptText.drinkHintCappuccino('105–155 g'),
    );
    expect(
      drinkHint(enText, Drink.cappuccino, MilkUnit.ml),
      'about 100–150 ml of milk, tall airy foam (1–2 cm), 150–180 ml cup.',
    );
    for (final drink in [
      Drink.macchiato,
      Drink.cortado,
      Drink.flatWhite,
      Drink.latte,
    ]) {
      expect(drinkHint(ptText, drink, MilkUnit.ml), contains('ml de leite'));
    }
    expect(drinkHint(ptText, Drink.other, MilkUnit.ml), isNull);

    final shot = Shot(
      id: 's',
      beanId: 'b1',
      doseGrams: 15,
      yieldGrams: 30,
      createdAt: fixtureDate,
    );
    expect(drinkTag(ptText, shot), isNull);
    expect(drinkTag(ptText, shot.copyWith(drink: Drink.latte)), 'Latte');
    expect(
      drinkTag(
        ptText,
        shot.copyWith(
          drink: Drink.cappuccino,
          milkAmount: 125,
          milkUnit: MilkUnit.g,
        ),
      ),
      'Cappuccino · 125 g',
    );
  });

  test('as bebidas com água: dica, rótulo e marca (#132)', () {
    expect(
      drinkHint(enText, Drink.americano, MilkUnit.g),
      'about 100–150 ml of hot water and the espresso, 180–240 ml cup.',
    );
    expect(
      drinkHint(ptText, Drink.longBlack, MilkUnit.ml),
      ptText.drinkHintLongBlack('60–100 ml'),
    );
    expect(
      drinkHint(ptText, Drink.icedAmericano, MilkUnit.ml),
      ptText.drinkHintIcedAmericano('100–150 ml'),
    );
    expect(
      drinkHint(ptText, Drink.espressoTonic, MilkUnit.ml),
      ptText.drinkHintEspressoTonic('100–150 ml'),
    );
    expect(waterLabel(ptText, Drink.espressoTonic), 'Tônica');
    expect(waterLabel(enText, Drink.americano), 'Water');

    final shot = Shot(
      id: 's',
      beanId: 'b1',
      doseGrams: 18,
      yieldGrams: 36,
      createdAt: fixtureDate,
      drink: Drink.americano,
      waterMl: 120,
    );
    expect(drinkTag(ptText, shot), 'Americano · 120 ml');
  });

  test('fora da proporção do estilo, o carimbo diz o lado (#185)', () {
    final short = stampFor(ptText, ShotStamp.short);
    final long = stampFor(ptText, ShotStamp.long);

    expect(short.text, 'curto');
    expect(long.text, 'longo');
    expect(short.warning && long.warning, isTrue);
  });
}
