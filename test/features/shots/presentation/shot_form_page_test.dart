import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

Future<void> openForm(
  WidgetTester tester, {
  LocalStore? store,
  String? location,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(shotsData()),
  location: location ?? Routes.newShot('b1'),
  locales: locales,
  size: size,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

Future<void> save(WidgetTester tester) => saveUntimed(tester);

void main() {
  testWidgets('nova: a receita da última extração, como num cardápio', (
    tester,
  ) async {
    await openForm(tester);

    expect(find.text(ptText.shotPrefilled('hoje, 09:05')), findsOneWidget);
    expect(find.text(ptText.shotRecipeTitle.toUpperCase()), findsOneWidget);
    expect(recipeValue(tester, ptText.shotDoseLabel), '18,0');
    expect(recipeValue(tester, ptText.shotYieldLabel), '36,0');
    // Cronometrada (#143): o tempo-alvo só informa; os dials são a receita.
    expect(recipeValue(tester, ptText.shotTargetTime), '25–32');
    expect(dialOf(ptText.shotDoseLabel), findsOneWidget);
    expect(dialOf(ptText.shotTimeLabel), findsNothing);
    expect(find.text(ptText.shotStart), findsOneWidget);
    // Sem cronômetro, o tempo vem vazio, com o da última como dica (#28).
    await untimed(tester);
    expect(find.text(ptText.shotTimeInstead), findsOneWidget);
    expect(recipeValue(tester, ptText.shotTimeLabel), '');
    expect(find.text(ptText.shotTimeLast(28)), findsOneWidget);
    expect(recipeValue(tester, ptText.shotGrindLabel), '12');
    // O alvo do estilo embaixo dele (#131).
    expect(
      find.text(ptText.shotTargets('25–32', '1:1,8–1:2,5')),
      findsOneWidget,
    );
    expect(find.text('g · 1:2,0'), findsOneWidget);
    expect(find.text('Kingrinder K6'), findsWidgets);
    // O raro fica em "Mais detalhes", fechado, com o resumo.
    expect(find.text(ptText.shotNotesLabel), findsNothing);
    expect(find.text('93 °C'), findsOneWidget);
    await openMoreDetails(tester);
    expect(recipeValue(tester, ptText.shotTemperatureShort), '93');
    // A avaliação vem depois, numa tela própria (#88).
    expect(find.byTooltip(ptText.shotRatingLabel(5)), findsNothing);
  });

  testWidgets('os dials andam 0,1 g e 1 s; a proporção e o "era" acompanham', (
    tester,
  ) async {
    await openForm(tester);

    await turnDial(tester, ptText.shotYieldLabel, -1);
    await turnDial(tester, ptText.shotTimeLabel, 2);
    await turnDial(tester, ptText.shotGrindLabel, 1);

    expect(recipeValue(tester, ptText.shotYieldLabel), '35,9');
    // Vazio, o primeiro clique parte do tempo da última (28 s).
    expect(recipeValue(tester, ptText.shotTimeLabel), '30');
    expect(recipeValue(tester, ptText.shotGrindLabel), '13');
    expect(find.text('g · 1:2,0'), findsOneWidget);
    expect(find.text(ptText.shotDialWas('36,0')), findsOneWidget);
    expect(find.text(ptText.shotDialWas('12')), findsOneWidget);

    // No ajuste grande, digitar também vale, com vírgula ou ponto.
    await setRecipe(tester, ptText.shotDoseLabel, '20.0');
    expect(recipeValue(tester, ptText.shotDoseLabel), '20.0');
    expect(find.text('g · 1:1,8'), findsOneWidget);
    // Na régua do ajuste grande, o número acompanha.
    await openDial(tester, ptText.shotDoseLabel);
    ruler(tester).onStep!(1);
    await tester.pump();
    expect(numberSheet(tester).display, '20,1');
    expect(ruler(tester).format(20.4), '20,4');
    // A dose não tem faixa.
    expect(numberSheet(tester).band, isNull);
    expect(find.text(ptText.shotDialWas('18,0')), findsWidgets);
  });

  testWidgets('a faixa do alvo na régua: rendimento, tempo e temperatura', (
    tester,
  ) async {
    await openForm(tester);

    // O rendimento pela proporção do estilo normal, com 18 g de dose.
    await openDial(tester, ptText.shotYieldLabel);
    expect(numberSheet(tester).band, (min: 18 * 1.8, max: 18 * 2.5));
    expect(find.text(ptText.targetOn('32,4–45,0 g')), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // O tempo vazio não tem frase; depois de um passo, tem.
    await openDial(tester, ptText.shotTimeLabel);
    expect(numberSheet(tester).status, isNull);
    expect(numberSheet(tester).band, (min: 25.0, max: 32.0));
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await setRecipe(tester, ptText.shotTimeLabel, '40');
    await openDial(tester, ptText.shotTimeLabel);
    expect(find.text(ptText.targetLonger('25–32 s')), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // A temperatura: 90 a 96 °C no espresso.
    await openMoreDetails(tester);
    await setRecipe(tester, ptText.shotTemperatureShort, '88');
    await openDial(tester, ptText.shotTemperatureShort);
    expect(find.text(ptText.targetColder('90–96 °C')), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // Sem dose, o rendimento fica sem faixa.
    await setRecipe(tester, ptText.shotDoseLabel, '');
    await openDial(tester, ptText.shotYieldLabel);
    expect(numberSheet(tester).band, isNull);
  });

  testWidgets('os dials não deixam passar de zero', (tester) async {
    await openForm(tester, location: Routes.newShot('b2'));

    // Primeira do grão: vazio, sem proporção.
    expect(find.text('g'), findsWidgets);
    await turnDial(tester, ptText.shotYieldLabel, -1);
    await turnDial(tester, ptText.shotTimeLabel, -1);

    expect(recipeValue(tester, ptText.shotYieldLabel), '0,0');
    // Sem tempo de antes, a régua parte do começo do alvo (25 s).
    expect(recipeValue(tester, ptText.shotTimeLabel), '24');
  });

  testWidgets('salvar sem o tempo pede o tempo, mesmo com a dica', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await save(tester);

    expect(find.text(ptText.shotTimeError), findsOneWidget);
    expect(find.text(ptText.shotDoseError), findsNothing);
    expect(store.writes, 0);
  });

  testWidgets('primeira do grão: salvar vazio mostra os erros', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store, location: Routes.newShot('b2'));

    expect(find.text(ptText.shotPrefilled('hoje, 09:05')), findsNothing);
    await save(tester);

    expect(find.text(ptText.shotDoseError), findsOneWidget);
    expect(find.text(ptText.shotYieldError), findsOneWidget);
    expect(find.text(ptText.shotTimeError), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('temperatura fora da faixa não salva', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await openMoreDetails(tester);
    await setRecipe(tester, ptText.shotTemperatureShort, '120');
    await save(tester);

    expect(find.text(ptText.shotTemperatureError(70, 100)), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('temperatura vazia: o primeiro clique parte de 93 °C', (
    tester,
  ) async {
    await openForm(tester, location: Routes.newShot('b2'));

    expect(find.text(ptText.shotMoreDetailsHint), findsOneWidget);
    await openMoreDetails(tester);
    await turnDial(tester, ptText.shotTemperatureShort, 1);
    expect(recipeValue(tester, ptText.shotTemperatureShort), '94');
  });

  testWidgets('salva a nova com moedor e volta ao grão, pedindo a avaliação', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    // O moedor se escolhe no ajuste grande da moagem.
    await openDial(tester, ptText.shotGrindLabel);
    expect(
      find.text('${ptText.shotGrindLabel} · Kingrinder K6'.toUpperCase()),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Comandante'));
    await tester.pump();
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      '13',
    );
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    // O filtro (#33): a anterior não tinha, então começa sem escolha.
    await openMoreDetails(tester);
    await tapOn(tester, find.text(ptText.basketTwoCups));
    await tapOn(tester, find.text(ptText.basketDoubleWall));
    final notes = find.widgetWithText(TextField, ptText.shotNotesLabel);
    await tester.ensureVisible(notes);
    await tester.pumpAndSettle();
    await tester.enterText(notes, ' Troquei o filtro ');
    await setRecipe(tester, ptText.shotTimeLabel, '27');
    await save(tester);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.beanId, 'b1');
    expect(shot.doseGrams, 18);
    expect(shot.grinderId, 'g2');
    expect(shot.grindSetting, '13');
    expect(shot.rating, isNull);
    expect(shot.notes, 'Troquei o filtro');
    expect(shot.basketSize, BasketSize.twoCups);
    expect(shot.basketWall, BasketWall.doubleWall);
    expect(find.byType(BeanDetailPane), findsOneWidget);
    // O cartão mostra só o que mudou em relação à referência, s2 (#87).
    expect(
      find.textContaining('Regulagem 13 · 2 xícaras · Parede dupla · 93 °C'),
      findsOneWidget,
    );
    // Sem avaliação: o aviso e o cartão levam até ela (#88).
    expect(find.text(ptText.shotSavedTasteLater), findsOneWidget);
    expect(find.textContaining('hoje, 10:00'), findsOneWidget);
    expect(find.text('${ptText.shotTaste} →'), findsWidgets);
    await tester.tap(find.widgetWithText(SnackBarAction, ptText.shotTaste));
    await tester.pumpAndSettle();
    expect(find.text(ptText.tastingHowWasIt), findsOneWidget);
  });

  testWidgets('o filtro vem da anterior; tocar de novo tira a escolha', (
    tester,
  ) async {
    // s1 é a mais recente do grão: a nova parte dela.
    final base = shotsData();
    final data = base.copyWith(
      shots: [
        for (final shot in base.shots)
          if (shot.id == 's1')
            shot.copyWith(
              basketSize: BasketSize.oneCup,
              basketWall: BasketWall.singleWall,
            )
          else
            shot,
      ],
    );
    final store = storeWith(data);
    await openForm(tester, store: store);

    expect(
      find.text(
        '${ptText.basketOneCup} · ${ptText.basketSingleWallShort} · 93 °C',
      ),
      findsOneWidget,
    );
    await openMoreDetails(tester);
    expect(isChosen(tester, ptText.basketOneCup), isTrue);
    expect(isChosen(tester, ptText.basketTwoCups), isFalse);

    await tapOn(tester, find.text(ptText.basketOneCup));
    expect(isChosen(tester, ptText.basketOneCup), isFalse);
    await tapOn(tester, find.text(ptText.basketSingleWall));
    await tapOn(tester, find.text(ptText.basketSingleWall));
    await setRecipe(tester, ptText.shotTimeLabel, '27');
    await save(tester);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.basketSize, isNull);
    expect(shot.basketWall, BasketWall.singleWall);
  });

  testWidgets('pode tirar o moedor', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await openDial(tester, ptText.shotGrindLabel);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kingrinder K6'));
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await setRecipe(tester, ptText.shotTimeLabel, '27');
    await save(tester);

    expect(shotById(savedData(store), 'novo')!.grinderId, isNull);
  });

  testWidgets('uma regulagem que não é número: só digitando', (tester) async {
    await openForm(tester);

    await setRecipe(tester, ptText.shotGrindLabel, '1-2-0');
    await openDial(tester, ptText.shotGrindLabel);
    expect(numberSheet(tester).onStep, isNull);
    expect(ruler(tester).onStep, isNull);
  });

  testWidgets('edita a extração, sem aviso de preenchimento', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store, location: Routes.editShot('b1', 's2'));

    expect(find.text(ptText.shotEditTitle), findsOneWidget);
    expect(find.textContaining('Preenchido'), findsNothing);
    expect(recipeValue(tester, ptText.shotDoseLabel), '18,5');
    // Editando não há "era": nada veio de outra extração.
    expect(find.textContaining(ptText.shotDialWas('')), findsNothing);
    await setRecipe(tester, ptText.shotTimeLabel, '26');
    await save(tester);

    expect(shotById(savedData(store), 's2')!.timeSeconds, 26);
  });

  testWidgets('com um moedor só: sem escolha, e ele é o usado', (tester) async {
    final store = storeWith(
      shotsData(
        grinders: [
          Grinder(id: 'g1', name: 'Kingrinder K6', createdAt: fixtureDate),
        ],
      ),
    );
    // A última do Mantiqueira não tem moedor: mesmo assim, vale o único.
    await openForm(tester, store: store, location: Routes.newShot('b2'));

    await setRecipe(tester, ptText.shotDoseLabel, '18');
    await setRecipe(tester, ptText.shotYieldLabel, '36');
    await setRecipe(tester, ptText.shotTimeLabel, '28');
    await openDial(tester, ptText.shotGrindLabel);
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await save(tester);

    expect(shotById(savedData(store), 'novo')!.grinderId, 'g1');
  });

  testWidgets('sem moedor cadastrado: o link leva aos moedores', (
    tester,
  ) async {
    await openForm(
      tester,
      store: storeWith(shotsData(grinders: const [])),
      location: Routes.newShot('b2'),
    );

    await openDial(tester, ptText.shotGrindLabel);
    await tester.tap(find.text(ptText.shotNoGrinder));
    await tester.pumpAndSettle();

    expect(find.byType(GrindersPane), findsOneWidget);
  });

  testWidgets('fechar volta ao grão sem salvar', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();

    expect(find.byType(BeanDetailPane), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('gravação que falha: avisa e fica no formulário', (tester) async {
    await openForm(
      tester,
      store: FailingLocalStore(storeWith(shotsData()).raw),
    );

    await setRecipe(tester, ptText.shotTimeLabel, '27');
    await save(tester);

    expect(find.text(ptText.saveError), findsOneWidget);
    expect(find.text(ptText.shotNew), findsOneWidget);
  });

  testWidgets('grão ou extração que não existe', (tester) async {
    await openForm(tester, location: Routes.editShot('b1', 'nada'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);
  });

  testWidgets('em tela larga e em inglês', (tester) async {
    await openForm(tester, locales: const [english], size: expandedSize);

    expect(find.text(enText.shotNew), findsOneWidget);
    expect(find.text(enText.shotPrefilled('today, 09:05')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text(enText.shotMoreDetails), findsOneWidget);
    await tester.tap(find.text(enText.shotMoreDetails));
    await tester.pumpAndSettle();
    expect(find.text(enText.shotBasketTitle.toUpperCase()), findsOneWidget);
    expect(find.text(enText.basketSingleWall), findsOneWidget);
    expect(find.text(enText.basketOneCupHint), findsOneWidget);
    expect(find.text(enText.shotBasketHint), findsOneWidget);
    expect(find.text(enText.shotTemperatureHint), findsOneWidget);
    expect(find.text(enText.drinkGroupTonic), findsOneWidget);
  });
}
