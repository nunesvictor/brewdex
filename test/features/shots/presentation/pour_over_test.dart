import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// [shotsData] com um coado do Mantiqueira (s9, ontem às 8:10, 3:45).
BrewData withPourOver({bool ground = false, bool reference = false}) {
  final base = shotsData();
  final data = base.copyWith(
    beans: [for (final bean in base.beans) bean.copyWith(ground: ground)],
    shots: [
      ...base.shots,
      Shot(
        id: 's9',
        beanId: 'b1',
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        timeSeconds: 225,
        grinderId: 'g1',
        grindSetting: '18',
        createdAt: DateTime(2026, 11, 28, 9, 30).toUtc(),
      ),
    ],
  );
  return reference ? setReference(data, 'b1', BrewMethod.pourOver, 's9') : data;
}

Future<void> openApp(
  WidgetTester tester, {
  required LocalStore store,
  String? location,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store,
  location: location,
  locales: locales,
  size: size,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pó de pacote no espresso: sem moedor, com o filtro (#85)', (
    tester,
  ) async {
    final store = storeWith(
      shotsData().copyWith(
        beans: [for (final b in shotsData().beans) b.copyWith(ground: true)],
      ),
    );
    // O b1 já tem espressos com moedor: a nova vem preenchida da última.
    await openApp(tester, store: store, location: Routes.bean('b1'));
    await tap(tester, find.text(ptText.shotNew));
    await tap(tester, find.text(ptText.methodEspresso));

    expect(find.text(ptText.shotGrinderLabel), findsNothing);
    expect(find.textContaining(ptText.shotGrindLabel), findsNothing);
    // O pó de pacote não tem regulagem: o dial é o da dose.
    expect(dialOf(ptText.shotDoseLabel), findsOneWidget);
    await openMoreDetails(tester);
    expect(find.text(ptText.shotBasketTitle.toUpperCase()), findsOneWidget);
    await setRecipe(tester, ptText.shotTimeLabel, '28');
    await saveUntimed(tester);

    // Mesmo vindo de uma extração com moedor, a nova sai sem ele.
    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.method, BrewMethod.espresso);
    expect(shot.grinderId, isNull);
    expect(shot.grindSetting, isNull);
  });

  testWidgets('pó de pacote: sem moedor, com o ponto de partida', (
    tester,
  ) async {
    final store = storeWith(
      shotsData().copyWith(
        beans: [for (final b in shotsData().beans) b.copyWith(ground: true)],
      ),
    );
    await openApp(tester, store: store, location: Routes.bean('b2'));
    await tap(tester, find.text(ptText.shotNew));
    await tap(tester, find.text(ptText.methodPourOver));

    expect(find.text(ptText.pourOverNew), findsOneWidget);
    expect(find.text(ptText.shotGrinderLabel), findsNothing);
    expect(find.text(ptText.pourOverGrindHint), findsNothing);
    expect(find.text(ptText.pourOverMoreDetailsHint), findsOneWidget);
    await openMoreDetails(tester);
    expect(find.text(ptText.shotBasketTitle.toUpperCase()), findsNothing);
    // Sem pó, sem sugestão.
    expect(find.text(ptText.pourOverSuggestion('480')), findsNothing);

    await setRecipe(tester, ptText.pourOverDoseLabel, '30');
    expect(find.text(ptText.pourOverSuggestion('480')), findsOneWidget);
    await tap(tester, find.text(ptText.pourOverUseSuggestion('480')));
    expect(find.text(ptText.pourOverSuggestion('480')), findsNothing);
    expect(find.textContaining('1:16,0', findRichText: true), findsOneWidget);
    await saveUntimed(tester);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.method, BrewMethod.pourOver);
    expect((shot.doseGrams, shot.yieldGrams), (30, 480));
    expect(shot.timeSeconds, isNull);
    expect(shot.grinderId, isNull);
    expect(find.text('30 g → 480 g'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CoffeeArtView && w.semanticLabel == ptText.methodPourOver,
      ),
      findsOneWidget,
    );
  });

  testWidgets('grão em grão: vem do último coado, com moedor e dica', (
    tester,
  ) async {
    final store = storeWith(withPourOver());
    await openApp(
      tester,
      store: store,
      location: Routes.newShot('b1', method: BrewMethod.pourOver),
    );

    expect(find.text(ptText.pourOverPrefilled('hoje, 09:30')), findsOneWidget);
    expect(recipeValue(tester, ptText.pourOverDoseLabel), '30');
    expect(recipeValue(tester, ptText.pourOverWaterLabel), '480');
    expect(recipeValue(tester, ptText.shotGrindLabel), '18');
    await openDial(tester, ptText.shotGrindLabel);
    expect(find.text(ptText.pourOverGrindHint), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // Os dials: 1 g de pó, 10 g de água; o tempo anda 5 s, em m:ss.
    await openDial(tester, ptText.pourOverDoseLabel);
    ruler(tester).onStep!(1);
    await tester.pump();
    expect(numberSheet(tester).display, '31');
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await turnDial(tester, ptText.pourOverWaterLabel, -1);
    expect(recipeValue(tester, ptText.pourOverDoseLabel), '31');
    expect(recipeValue(tester, ptText.pourOverWaterLabel), '470');
    await turnDial(tester, ptText.pourOverTimeShort, 1);
    expect(recipeValue(tester, ptText.pourOverTimeShort), '3:50');
    await openDial(tester, ptText.pourOverWaterLabel);
    // A água pela proporção do coado (1:15 a 1:17) com 31 g de pó.
    expect(find.text(ptText.targetOn('465–527 g')), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await openDial(tester, ptText.pourOverTimeShort);
    expect(ruler(tester).format(245), '4:05');
    // O alvo do coado (2:30 a 4:00), em dourado e por extenso.
    expect(numberSheet(tester).band, (min: 150.0, max: 240.0));
    expect(find.text(ptText.targetOn('2:30–4:00')), findsOneWidget);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();

    // O campo só aceita números e ":"; 3:75 não é um tempo.
    await setRecipe(tester, ptText.pourOverTimeShort, '3:75');
    await saveUntimed(tester);
    expect(find.text(ptText.pourOverTimeError), findsOneWidget);

    await setRecipe(tester, ptText.pourOverTimeShort, '3:50');
    await saveUntimed(tester);
    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.timeSeconds, 230);
    expect(shot.grindSetting, '18');
    expect(find.text('31 g → 470 g · 3:50'), findsOneWidget);
  });

  testWidgets('editar o coado mostra o tempo em m:ss', (tester) async {
    await openApp(
      tester,
      store: storeWith(withPourOver()),
      location: Routes.editShot('b1', 's9'),
    );

    expect(find.text(ptText.pourOverEditTitle), findsOneWidget);
    expect(recipeValue(tester, ptText.pourOverTimeShort), '3:45');
  });

  testWidgets('uma referência por método, cada uma com o Repetir', (
    tester,
  ) async {
    await openApp(
      tester,
      store: storeWith(withPourOver(reference: true)),
      location: Routes.bean('b1'),
    );

    expect(find.byType(ReferenceCard), findsNWidgets(2));
    expect(
      find.text(ptText.referenceTitleMethod(ptText.methodEspresso)),
      findsOneWidget,
    );
    expect(
      find.text(ptText.referenceTitleMethod(ptText.methodPourOver)),
      findsOneWidget,
    );
    expect(find.text('30 g → 480 g em 3:45'), findsOneWidget);

    await tap(tester, find.text(ptText.referenceRepeat).last);
    expect(find.text(ptText.pourOverNew), findsOneWidget);
    expect(find.text(ptText.shotPrefilledReference), findsOneWidget);
  });

  testWidgets('a referência do coado marca o cartão com a estrela', (
    tester,
  ) async {
    await openApp(tester, store: storeWith(withPourOver(reference: true)));

    // A receita fica no detalhe do grão; no cartão, só a estrela (v1.0.1).
    expect(find.text('★'), findsOneWidget);
    expect(
      find.text('${ptText.methodPourOver} · 30 g → 480 g em 3:45'),
      findsNothing,
    );
  });

  testWidgets('em tela larga e em inglês', (tester) async {
    await openApp(
      tester,
      store: storeWith(withPourOver()),
      location: Routes.newShot('b2', method: BrewMethod.pourOver),
      locales: const [english],
      size: expandedSize,
    );

    expect(find.text(enText.pourOverNew), findsOneWidget);
    expect(rowOf(enText.pourOverDoseLabel), findsOneWidget);
    expect(dialOf(enText.pourOverWaterLabel), findsOneWidget);
    expect(rowOf(enText.shotTargetTime), findsOneWidget);
    expect(find.text(enText.pourOverStart), findsOneWidget);
    expect(find.text(enText.pourOverMoreDetailsHint), findsOneWidget);
    expect(enText.pourOverSuggestion('480'), contains('1:16'));
    expect(enText.methodPourOverHint, contains('paper filter'));
  });

  testWidgets('trocar de garrafa: o pó segue a água (#70)', (tester) async {
    final store = storeWith(withPourOver());
    await openApp(
      tester,
      store: store,
      location: Routes.newShot('b1', method: BrewMethod.pourOver),
    );
    // Preenchido com 30 g → 480 g: nada a sugerir.
    expect(find.textContaining('Para manter'), findsNothing);

    await setRecipe(tester, ptText.pourOverWaterLabel, '300');
    expect(
      find.text(ptText.pourOverKeepCoffee('1:16,0', '19')),
      findsOneWidget,
    );
    expect(find.text(ptText.pourOverSuggestionHint), findsNothing);
    await tap(tester, find.text(ptText.pourOverUseSuggestion('19')));
    expect(recipeValue(tester, ptText.pourOverDoseLabel), '19');
    expect(find.textContaining('Para manter'), findsNothing);

    // Agora o pó: girar conta como mexer no pó, e a água segue.
    await openDial(tester, ptText.pourOverDoseLabel);
    ruler(tester).onStep!(1);
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    expect(
      find.text(ptText.pourOverKeepWater('1:16,0', '320')),
      findsOneWidget,
    );
  });

  testWidgets('vazio: com só a água, sugere o pó', (tester) async {
    await openApp(
      tester,
      store: storeWith(shotsData()),
      location: Routes.newShot('b2', method: BrewMethod.pourOver),
    );

    await setRecipe(tester, ptText.pourOverWaterLabel, '500');
    expect(find.text(ptText.pourOverSuggestionCoffee('31')), findsOneWidget);
    await tap(tester, find.text(ptText.pourOverUseSuggestion('31')));
    expect(recipeValue(tester, ptText.pourOverDoseLabel), '31');
  });

  test('os textos novos em inglês', () {
    expect(enText.pourOverSuggestionCoffee('31'), contains('31 g of coffee'));
    expect(
      enText.pourOverKeepWater('1:16.0', '320'),
      'To keep the previous ratio (1:16.0): 320 g of water',
    );
    expect(
      enText.pourOverKeepCoffee('1:16.0', '19'),
      contains('19 g of coffee'),
    );
  });
}
