import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/presentation/milk_dialog.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/shots/presentation/shot_list.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

final italac = Milk(
  id: 'm1',
  name: 'Italac integral',
  kind: MilkKind.whole,
  createdAt: fixtureDate,
);

/// Os dados das extrações com um leite cadastrado.
BrewData drinkData({List<Shot> extra = const []}) {
  final data = shotsData();
  return data.copyWith(milks: [italac], shots: [...data.shots, ...extra]);
}

Future<MemoryLocalStore> open(
  WidgetTester tester,
  String location, {
  BrewData? data,
  List<Locale> locales = const [portuguese],
}) async {
  final store = storeWith(data ?? drinkData());
  await pumpFullApp(
    tester,
    store: store,
    location: location,
    locales: locales,
    overrides: [
      clockProvider.overrideWithValue(() => today),
      newIdProvider.overrideWithValue(() => 'novo'),
    ],
  );
  return store;
}

/// Na linha [row], escolhe [label] na folha de escolha e toca "Pronto".
Future<void> pick(WidgetTester tester, String row, String label) async {
  await tapOn(tester, rowOf(row));
  await tapOn(tester, find.text(label).last);
  await tapOn(tester, find.text(ptText.choiceDone));
}

/// Na linha [row], digita [text] na folha do número e toca "Pronto".
Future<void> type(WidgetTester tester, String row, String text) async {
  await tapOn(tester, rowOf(row));
  await tester.enterText(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    ),
    text,
  );
  await tester.pump();
  await tapOn(tester, find.text(ptText.actionDone));
}

Finder hint(String text) => find.textContaining(text, findRichText: true);

/// Abre "Mais detalhes" e toca no copo [label] (#142).
Future<void> pickCup(WidgetTester tester, String label) async {
  await openMoreDetails(tester);
  await tapOn(tester, find.text(label));
}

Future<void> save(WidgetTester tester) => saveUntimed(tester);

Shot savedShot(MemoryLocalStore store, String id) =>
    savedData(store).shots.firstWhere((s) => s.id == id);

/// Um cappuccino do grão b1, a extração mais recente.
Shot cappuccino({String? milkId = 'm1', double? amount = 125}) => Shot(
  id: 'c1',
  beanId: 'b1',
  doseGrams: 15,
  yieldGrams: 30,
  timeSeconds: 21,
  createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
  acidity: TasteLevel.high,
  rating: 5,
  drink: Drink.cappuccino,
  milkId: milkId,
  milkAmount: amount,
  milkUnit: MilkUnit.g,
  foam: Foam.thick,
);

void main() {
  group('no preparo', () {
    testWidgets('começa em "Puro", sem os campos do leite', (tester) async {
      await open(tester, Routes.newShot('b1'));
      await openMoreDetails(tester);

      expect(isChosen(tester, ptText.drinkGroupPure), isTrue);
      expect(rowOf(ptText.shotDrinkLabel), findsNothing);
      expect(rowOf(ptText.shotMilkLabel), findsNothing);
      expect(find.text(ptText.shotMilkWhich), findsNothing);
    });

    testWidgets('a dica segue a unidade; salva a bebida inteira', (
      tester,
    ) async {
      final store = await open(tester, Routes.newShot('b1'));
      await setRecipe(tester, ptText.shotTimeLabel, '27');

      // O copo com leite começa no cappuccino; a folha tem só os com leite,
      // cada um com a sua frase.
      await pickCup(tester, ptText.drinkGroupMilkShort);
      expect(hint(ptText.drinkHintCappuccino('100–150 ml')), findsOneWidget);
      await tapOn(tester, rowOf(ptText.shotDrinkLabel));
      expect(find.text(ptText.drinkAmericano), findsNothing);
      expect(find.text(ptText.drinkHintLatte('180–250 ml')), findsOneWidget);
      await tapOn(tester, find.text(ptText.drinkCappuccino).last);
      await tapOn(tester, find.text(ptText.choiceDone));

      // O leite na folha do número: a unidade em cima, a faixa em dourado.
      await tapOn(tester, rowOf(ptText.shotMilkLabel));
      expect(numberSheet(tester).band, (min: 100.0, max: 150.0));
      await tester.tap(find.widgetWithText(ChoiceChip, 'g'));
      await tester.pumpAndSettle();
      expect(hint(ptText.drinkHintCappuccino('105–155 g')), findsOneWidget);
      await type(tester, ptText.shotMilkLabel, '125');
      await tapOn(tester, rowOf(ptText.shotMilkLabel));
      expect(find.text(ptText.targetOn('105–155 g')), findsOneWidget);
      await tester.tap(find.byTooltip(ptText.stepMore));
      await tester.pump();
      expect(numberSheet(tester).display, '130');
      await tester.tap(find.byTooltip(ptText.stepLess));
      await tester.pump();
      await tapOn(tester, find.text(ptText.actionDone));

      // Na folha, o tipo embaixo do nome (#123); escolhido, só o nome.
      await tapOn(tester, rowOf(ptText.shotMilkWhich));
      expect(find.text('integral'), findsOneWidget);
      await tapOn(tester, find.text('Italac integral'));
      await tapOn(tester, find.text(ptText.choiceDone));
      expect(
        tester.widget<RecipeRow>(rowOf(ptText.shotMilkWhich)).value,
        'Italac integral',
      );
      await pick(tester, ptText.shotFoamLabel, ptText.foamThick);
      await save(tester);

      final shot = savedShot(store, 'novo');
      expect(shot.drink, Drink.cappuccino);
      expect(shot.milkAmount, 125);
      expect(shot.milkUnit, MilkUnit.g);
      expect(shot.milkId, 'm1');
      expect(shot.foam, Foam.thick);
    });

    testWidgets('"Outra" não tem dica; o leite zero é recusado', (
      tester,
    ) async {
      final store = await open(tester, Routes.newShot('b1'));
      await setRecipe(tester, ptText.shotTimeLabel, '27');
      await pickCup(tester, ptText.drinkGroupMilkShort);
      await pick(tester, ptText.shotDrinkLabel, ptText.drinkOther);
      expect(hint('de leite'), findsNothing);

      // Sem faixa, a régua começa do zero.
      await tapOn(tester, rowOf(ptText.shotMilkLabel));
      expect(numberSheet(tester).band, isNull);
      expect(numberSheet(tester).value, 0);
      await tapOn(tester, find.text(ptText.actionDone));
      await type(tester, ptText.shotMilkLabel, '0');
      await save(tester);
      expect(find.text(ptText.shotMilkError), findsOneWidget);
      expect(store.writes, 0);

      // Voltar para "Puro" descarta o leite; tocar de novo não muda nada.
      await pickCup(tester, ptText.drinkGroupPure);
      await pickCup(tester, ptText.drinkGroupPure);
      await save(tester);
      expect(savedShot(store, 'novo').drink, isNull);
      expect(savedShot(store, 'novo').milkAmount, isNull);
    });

    testWidgets('"Novo leite…" cadastra sem sair e já escolhe', (tester) async {
      final store = await open(tester, Routes.newShot('b1'));
      await setRecipe(tester, ptText.shotTimeLabel, '27');
      await pickCup(tester, ptText.drinkGroupMilkShort);
      await pick(tester, ptText.shotDrinkLabel, ptText.drinkLatte);

      // Cancelar volta para o que estava.
      await tapOn(tester, rowOf(ptText.shotMilkWhich));
      await tapOn(tester, find.text(ptText.shotMilkNew));
      expect(find.text(ptText.milkNew.toUpperCase()), findsOneWidget);
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();
      expect(find.text(ptText.shotMilkNone), findsOneWidget);

      await tapOn(tester, rowOf(ptText.shotMilkWhich));
      await tapOn(tester, find.text(ptText.shotMilkNew));
      await tester.enterText(
        find.descendant(
          of: find.byType(MilkDialog),
          matching: find.byType(TextField),
        ),
        'Aveia barista',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MilkDialog),
          matching: find.text(ptText.actionSave),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aveia barista'), findsOneWidget);
      await save(tester);

      expect(savedShot(store, 'novo').milkId, 'novo');
      expect(savedData(store).milks.map((m) => m.name), [
        'Italac integral',
        'Aveia barista',
      ]);
    });

    testWidgets('a nova usa a unidade da última bebida', (tester) async {
      await open(
        tester,
        Routes.newShot('b2'),
        data: drinkData(extra: [cappuccino()]),
      );
      await pickCup(tester, ptText.drinkGroupMilkShort);
      await pick(tester, ptText.shotDrinkLabel, ptText.drinkFlatWhite);

      expect(hint(ptText.drinkHintFlatWhite('105–135 g')), findsOneWidget);
    });

    testWidgets('o Repetir traz a bebida; o leite apagado vira "sem leite"', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b1'),
        data: drinkData(extra: [cappuccino(milkId: 'apagado')]),
      );
      // Fechado, o resumo já diz a bebida.
      expect(find.text(ptText.drinkCappuccino), findsOneWidget);
      await openMoreDetails(tester);
      await tester.ensureVisible(rowOf(ptText.shotFoamLabel));
      await tester.pumpAndSettle();

      expect(isChosen(tester, ptText.drinkGroupMilkShort), isTrue);
      expect(find.text(ptText.drinkCappuccino), findsOneWidget);
      expect(
        tester.widget<RecipeRow>(rowOf(ptText.shotMilkLabel)).value,
        '125',
      );
      expect(find.text(ptText.shotMilkNone), findsOneWidget);
      expect(find.text(ptText.foamThick), findsOneWidget);
    });

    testWidgets('no coado, sem bebida', (tester) async {
      await open(tester, Routes.newShot('b1', method: BrewMethod.pourOver));
      await openMoreDetails(tester);

      expect(find.text(ptText.drinkGroupPure), findsNothing);
    });
  });

  group('no cartão e no detalhe', () {
    testWidgets('o cartão tem a marca e não tem dica de dial-in', (
      tester,
    ) async {
      await open(
        tester,
        Routes.bean('b1'),
        data: drinkData(extra: [cappuccino()]),
      );

      final card = find.ancestor(
        of: find.text('Cappuccino · 125 g'),
        matching: find.byType(ShotCard),
      );
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text(ptText.dialInGrindFinerEspresso('25–32 s')),
        ),
        findsNothing,
      );
    });

    testWidgets('o detalhe tem o bloco Bebida, sem dica de dial-in', (
      tester,
    ) async {
      await open(
        tester,
        Routes.shot('b1', 'c1'),
        data: drinkData(extra: [cappuccino()]),
      );

      expect(find.byType(ShotDetailPage), findsOneWidget);
      expect(find.text(ptText.shotDrinkLabel.toUpperCase()), findsOneWidget);
      expect(find.text(ptText.drinkCappuccino), findsOneWidget);
      // A quantidade e, ao lado, o leite (#147).
      expect(find.text('125 g'), findsOneWidget);
      expect(find.text('Italac integral'), findsOneWidget);
      // Embaixo, o que o nome não diz (#123).
      expect(find.text('integral'), findsOneWidget);
      expect(find.text(ptText.foamThick), findsOneWidget);
      expect(find.text(ptText.shotDrinkNoTip), findsOneWidget);
      expect(
        find.text(ptText.dialInGrindFinerEspresso('25–32 s')),
        findsNothing,
      );
    });

    testWidgets('sem leite nem espuma anotados, os traços', (tester) async {
      await open(
        tester,
        Routes.shot('b1', 'c1'),
        data: drinkData(
          extra: [
            cappuccino(
              milkId: null,
              amount: null,
            ).copyWith(foam: null, drink: Drink.other),
          ],
        ),
        locales: const [english],
      );

      expect(find.text(enText.drinkOther), findsOneWidget);
      // Sem leite nem espuma anotados, o traço nas duas linhas.
      for (final label in [enText.shotMilkLabel, enText.shotFoamLabel]) {
        expect(
          find.descendant(
            of: find.widgetWithText(RecipeRow, label),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('o espresso puro não tem o bloco', (tester) async {
      await open(tester, Routes.shot('b1', 's1'));

      expect(find.text(ptText.shotDrinkNoTip), findsNothing);
    });
  });
}
