import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// [shotsData] com uma prensa do b1 (s9: 30 g → 450 g, infusão de 3:15,
/// ácida).
BrewData withPress() {
  final base = shotsData();
  return base.copyWith(
    shots: [
      ...base.shots,
      Shot(
        id: 's9',
        beanId: 'b1',
        method: BrewMethod.frenchPress,
        doseGrams: 30,
        yieldGrams: 450,
        timeSeconds: 195,
        grinderId: 'g1',
        grindSetting: '22',
        acidity: TasteLevel.high,
        bitterness: TasteLevel.low,
        createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
      ),
    ],
  );
}

Future<void> openApp(
  WidgetTester tester, {
  required LocalStore store,
  required String location,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store,
  location: location,
  locales: locales,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

void main() {
  testWidgets('a prensa é o terceiro método da "Nova extração" (#138)', (
    tester,
  ) async {
    await openApp(
      tester,
      store: storeWith(shotsData()),
      location: Routes.bean('b2'),
    );
    await tapOn(tester, find.text(ptText.shotNew));

    expect(find.text(ptText.methodFrenchPressHint), findsOneWidget);
    await tapOn(tester, find.text(ptText.methodFrenchPress));
    expect(find.text(ptText.frenchPressNew), findsOneWidget);
    expect(find.text(ptText.frenchPressStart), findsOneWidget);
  });

  testWidgets('a nova vem da última prensa; tempo, erro e moagem', (
    tester,
  ) async {
    final store = storeWith(withPress());
    await openApp(
      tester,
      store: store,
      location: Routes.newShot('b1', method: BrewMethod.frenchPress),
    );

    expect(
      find.text(ptText.frenchPressPrefilled('hoje, 09:30')),
      findsOneWidget,
    );
    // A moagem, no ajuste grande, com a dica da prensa.
    await openDial(tester, ptText.shotGrindLabel);
    expect(find.text(ptText.frenchPressGrindHint), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // Sem cronômetro, o tempo vazio parte do da última prensa (3:15).
    await setRecipe(tester, ptText.frenchPressTimeShort, '');
    await turnDial(tester, ptText.frenchPressTimeShort, 1);
    expect(recipeValue(tester, ptText.frenchPressTimeShort), '3:20');

    await setRecipe(tester, ptText.frenchPressTimeShort, '4:75');
    await saveUntimed(tester);
    expect(find.text(ptText.frenchPressTimeError), findsOneWidget);

    await setRecipe(tester, ptText.frenchPressTimeShort, '4:30');
    await saveUntimed(tester);
    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.method, BrewMethod.frenchPress);
    expect((shot.doseGrams, shot.yieldGrams, shot.timeSeconds), (30, 450, 270));
  });

  testWidgets('pela água, o ponto de partida diz o pó (1:15)', (tester) async {
    await openApp(
      tester,
      store: storeWith(shotsData()),
      location: Routes.newShot('b2', method: BrewMethod.frenchPress),
    );

    await setRecipe(tester, ptText.pourOverWaterLabel, '450');
    expect(find.text(ptText.frenchPressSuggestionCoffee('30')), findsOneWidget);
    // Sem prensa de antes, o tempo vazio começa no alvo, 4:00.
    await turnDial(tester, ptText.frenchPressTimeShort, 1);
    expect(recipeValue(tester, ptText.frenchPressTimeShort), '4:05');
  });

  testWidgets('editar; na lista, a marca e a dica da infusão', (tester) async {
    await openApp(
      tester,
      store: storeWith(withPress()),
      location: Routes.editShot('b1', 's9'),
    );
    expect(find.text(ptText.frenchPressEditTitle), findsOneWidget);
    expect(recipeValue(tester, ptText.frenchPressTimeShort), '3:15');

    await openApp(
      tester,
      store: storeWith(withPress()),
      location: Routes.bean('b1'),
    );
    expect(find.text('30 g → 450 g · 3:15'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CoffeeArtView && w.art == CoffeeArt.frenchPress,
      ),
      findsOneWidget,
    );
    expect(find.text(ptText.dialInLongerSteep), findsOneWidget);
  });

  testWidgets('em inglês', (tester) async {
    await openApp(
      tester,
      store: storeWith(withPress()),
      location: Routes.newShot('b1', method: BrewMethod.frenchPress),
      locales: const [english],
    );

    expect(find.text(enText.frenchPressNew), findsOneWidget);
    expect(find.text(enText.frenchPressStart), findsOneWidget);
  });
}
