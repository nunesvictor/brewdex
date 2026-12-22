import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/shots/presentation/shot_list.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

typedef DrinkDropdown = DropdownButtonFormField<Object?>;
typedef UnitDropdown = DropdownButtonFormField<MilkUnit>;
typedef MilkDropdown = DropdownButtonFormField<String?>;
typedef FoamDropdown = DropdownButtonFormField<Foam?>;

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

/// A lista "Qual leite" (a do moedor tem o mesmo tipo).
Finder get milkDropdown => find.ancestor(
  of: find.text(ptText.shotMilkWhich),
  matching: find.byType(MilkDropdown),
);

/// Abre a lista [dropdown] (rolando até ela) e escolhe [label].
Future<void> pick(WidgetTester tester, Object dropdown, String label) async {
  final finder = dropdown is Finder ? dropdown : find.byType(dropdown as Type);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Finder hint(String text) => find.textContaining(text, findRichText: true);

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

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
    testWidgets('começa em "Só o espresso", sem os campos do leite', (
      tester,
    ) async {
      await open(tester, Routes.newShot('b1'));
      await tester.ensureVisible(find.byType(DrinkDropdown));

      expect(find.text(ptText.shotDrinkLabel), findsOneWidget);
      expect(find.text(ptText.drinkNone), findsOneWidget);
      expect(find.byType(UnitDropdown), findsNothing);
      expect(find.text(ptText.shotMilkWhich), findsNothing);
    });

    testWidgets('a dica segue a unidade; salva a bebida inteira', (
      tester,
    ) async {
      final store = await open(tester, Routes.newShot('b1'));
      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotTimeLabel),
        '27',
      );

      await pick(tester, DrinkDropdown, ptText.drinkCappuccino);
      expect(hint(ptText.drinkHintCappuccino('100–150 ml')), findsOneWidget);
      await pick(tester, UnitDropdown, 'g');
      expect(hint(ptText.drinkHintCappuccino('105–155 g')), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotMilkLabel),
        '125',
      );
      // Na lista, o tipo ao lado do nome (#123); escolhido, só o nome.
      await pick(tester, milkDropdown, 'Italac integral · integral');
      expect(
        find.descendant(
          of: milkDropdown,
          matching: find.text('Italac integral'),
        ),
        findsOneWidget,
      );
      await pick(tester, FoamDropdown, ptText.foamThick);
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
      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotTimeLabel),
        '27',
      );
      await pick(tester, DrinkDropdown, ptText.drinkOther);
      expect(hint('de leite'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotMilkLabel),
        '0',
      );
      await save(tester);
      expect(find.text(ptText.shotMilkError), findsOneWidget);
      expect(store.writes, 0);

      // Voltar para "Só o espresso" descarta o leite.
      await pick(tester, DrinkDropdown, ptText.drinkNone);
      await save(tester);
      expect(savedShot(store, 'novo').drink, isNull);
      expect(savedShot(store, 'novo').milkAmount, isNull);
    });

    testWidgets('"Novo leite…" cadastra sem sair e já escolhe', (tester) async {
      final store = await open(tester, Routes.newShot('b1'));
      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotTimeLabel),
        '27',
      );
      await pick(tester, DrinkDropdown, ptText.drinkLatte);

      // Cancelar volta para o que estava.
      await pick(tester, milkDropdown, ptText.shotMilkNew);
      expect(find.text(ptText.milkNew), findsOneWidget);
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();
      expect(find.text(ptText.shotMilkNone), findsOneWidget);

      await pick(tester, milkDropdown, ptText.shotMilkNew);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Aveia barista',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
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
      await pick(tester, DrinkDropdown, ptText.drinkFlatWhite);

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
      await tester.ensureVisible(find.byType(FoamDropdown));
      await tester.pumpAndSettle();

      expect(find.text(ptText.drinkCappuccino), findsOneWidget);
      expect(
        find.widgetWithText(TextField, ptText.shotMilkLabel),
        findsOneWidget,
      );
      expect(find.text('125'), findsOneWidget);
      expect(find.text(ptText.shotMilkNone), findsOneWidget);
      expect(find.text(ptText.foamThick), findsOneWidget);
    });

    testWidgets('no coado, sem bebida', (tester) async {
      await open(tester, Routes.newShot('b1', method: BrewMethod.pourOver));

      expect(find.byType(DrinkDropdown), findsNothing);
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
      expect(find.text('125 g · Italac integral'), findsOneWidget);
      // Embaixo, o que o nome não diz (#123).
      expect(find.text('integral'), findsOneWidget);
      expect(find.text(ptText.foamThick), findsOneWidget);
      expect(find.text(ptText.shotDrinkNoDialIn), findsOneWidget);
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
      // Leite e espuma; filtro, moedor, regulagem e temperatura; doçura,
      // amargor e corpo.
      expect(find.text('—'), findsNWidgets(9));
    });

    testWidgets('o espresso puro não tem o bloco', (tester) async {
      await open(tester, Routes.shot('b1', 's1'));

      expect(find.text(ptText.shotDrinkNoDialIn), findsNothing);
    });
  });
}
