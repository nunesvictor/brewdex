import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';
import 'drink_test.dart'
    show
        DrinkChoice,
        drinkData,
        hint,
        milkDropdown,
        open,
        pickCup,
        save,
        savedShot;

/// Uma bebida com água do grão b1, a extração mais recente: ácida e
/// rápida, com dica de ajuste quando a bebida a deixa.
Shot withWater(Drink drink, {int? water = 120}) => Shot(
  id: 'w1',
  beanId: 'b1',
  doseGrams: 15,
  yieldGrams: 30,
  timeSeconds: 21,
  createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
  acidity: TasteLevel.high,
  drink: drink,
  waterMl: water,
);

Finder waterField(String label) => find.widgetWithText(TextField, label);

void main() {
  group('no preparo (#132)', () {
    testWidgets('o copo com água: só as com água; o americano pede a água', (
      tester,
    ) async {
      final store = await open(tester, Routes.newShot('b1'));
      await setRecipe(tester, ptText.shotTimeLabel, '27');

      await pickCup(tester, ptText.drinkGroupWaterShort);
      await tester.tap(find.byType(DrinkChoice));
      await tester.pumpAndSettle();
      expect(find.text(ptText.drinkCappuccino), findsNothing);
      expect(find.text(ptText.drinkEspressoTonic), findsNothing);
      await tester.tap(find.text(ptText.drinkAmericano).last);
      await tester.pumpAndSettle();

      expect(hint(ptText.drinkHintAmericano('100–150 ml')), findsOneWidget);
      expect(waterField(ptText.shotWaterLabel), findsOneWidget);
      expect(milkDropdown, findsNothing);
      expect(find.text(ptText.shotFoamLabel), findsNothing);

      await tester.enterText(waterField(ptText.shotWaterLabel), '120');
      await save(tester);

      final shot = savedShot(store, 'novo');
      expect(shot.drink, Drink.americano);
      expect(shot.waterMl, 120);
      expect(shot.milkAmount, isNull);
      expect(shot.milkUnit, isNull);
    });

    testWidgets('na tônica, sem lista; a água zero é recusada', (tester) async {
      final store = await open(tester, Routes.newShot('b1'));
      await setRecipe(tester, ptText.shotTimeLabel, '27');
      await pickCup(tester, ptText.drinkGroupTonic);

      expect(find.byType(DrinkChoice), findsNothing);
      expect(waterField(ptText.shotTonicLabel), findsOneWidget);
      await tester.enterText(waterField(ptText.shotTonicLabel), '0');
      await save(tester);
      expect(find.text(ptText.shotWaterError), findsOneWidget);

      await tester.enterText(waterField(ptText.shotTonicLabel), '');
      await save(tester);
      expect(savedShot(store, 'novo').drink, Drink.espressoTonic);
      expect(savedShot(store, 'novo').waterMl, isNull);
    });

    testWidgets('a nova vem com a água da anterior', (tester) async {
      await open(
        tester,
        Routes.newShot('b1'),
        data: drinkData(extra: [withWater(Drink.longBlack, water: 80)]),
      );
      await openMoreDetails(tester);

      expect(isChosen(tester, ptText.drinkGroupWaterShort), isTrue);
      expect(
        tester
            .widget<TextField>(waterField(ptText.shotWaterLabel))
            .controller!
            .text,
        '80',
      );
    });
  });

  group('no detalhe', () {
    testWidgets('com água: a água, e a dica de ajuste continua', (
      tester,
    ) async {
      await open(
        tester,
        Routes.shot('b1', 'w1'),
        data: drinkData(extra: [withWater(Drink.americano)]),
      );

      expect(find.text(ptText.drinkAmericano), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('ml'), findsOneWidget);
      expect(find.text(ptText.shotMilkLabel), findsNothing);
      expect(find.text(ptText.shotDrinkNoTip), findsNothing);
      expect(find.byType(DialInTipBox), findsOneWidget);
    });

    testWidgets('espresso tônica: sem dica, e diz por quê', (tester) async {
      await open(
        tester,
        Routes.shot('b1', 'w1'),
        data: drinkData(extra: [withWater(Drink.espressoTonic, water: null)]),
        locales: const [english],
      );

      expect(find.text(enText.shotTonicLabel), findsOneWidget);
      expect(find.text(enText.shotTonicNoTip), findsOneWidget);
      expect(find.byType(DialInTipBox), findsNothing);
    });
  });

  test('na comparação, a água no lugar do leite', () {
    final data = drinkData(extra: [withWater(Drink.americano)]);
    final bean = data.beans.first;
    final s1 = data.shots.firstWhere((s) => s.id == 's1');
    final rows = compareRows(
      enText,
      data,
      bean,
      withWater(Drink.americano),
      s1,
    );
    final row = rows.firstWhere((r) => r.label == enText.shotWaterLabel);

    expect((row.a, row.b), ('120 ml', '—'));
    expect(rows.map((r) => r.label), isNot(contains(enText.shotMilkLabel)));
    expect(
      compareRows(
        enText,
        data,
        bean,
        withWater(Drink.americano, water: null),
        s1,
      ).firstWhere((r) => r.label == enText.shotWaterLabel).a,
      '—',
    );
  });
}
