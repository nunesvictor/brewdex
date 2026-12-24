import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_form_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

Future<void> open(
  WidgetTester tester,
  String location, {
  LocalStore? store,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(shotsData()),
  location: location,
  locales: locales,
  size: size,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

String? referenceOf(MemoryLocalStore store, String beanId) =>
    beanById(savedData(store), beanId)!.references[BrewMethod.espresso];

/// O ⋮ da extração cuja receita é [recipe].
Future<void> openMenuOf(WidgetTester tester, String recipe) async {
  final card = find.ancestor(
    of: find.text(recipe),
    matching: find.byType(Card),
  );
  await tester.tap(
    find.descendant(of: card, matching: find.byTooltip(ptText.shotActions)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('o grão mostra a referência no topo, e a extração ganha o selo', (
    tester,
  ) async {
    await open(tester, Routes.bean('b1'));

    expect(find.byType(ReferenceCard), findsOneWidget);
    expect(find.text('18,5 g → 38 g em 24 s'), findsOneWidget);
    expect(find.text('Comandante · 1:2,1'), findsOneWidget);
    expect(find.text(ptText.referenceBadge), findsOneWidget);
    expect(
      find.textContaining(ptText.referenceHint, findRichText: true),
      findsNothing,
    );
  });

  testWidgets('Repetir abre a nova preenchida com a referência', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await open(tester, Routes.bean('b1'), store: store);

    await tester.tap(find.text(ptText.referenceRepeat));
    await tester.pumpAndSettle();

    expect(find.byType(ShotFormPage), findsOneWidget);
    expect(find.text(ptText.shotPrefilledReference), findsOneWidget);
    expect(recipeValue(tester, ptText.shotDoseLabel), '18,5');
    // O tempo vem vazio, com o da referência como dica (#28).
    await untimed(tester);
    expect(find.text(ptText.shotTimeReference(24)), findsOneWidget);
    await setRecipe(tester, ptText.shotTimeLabel, '25');
    await saveUntimed(tester);
    final saved = savedData(store).shots.firstWhere((s) => s.id == 'novo');
    expect(saved.yieldGrams, 38);
    expect(saved.grinderId, 'g2');
    expect(saved.timeSeconds, 25);
  });

  testWidgets('usar como referência troca, com Desfazer', (tester) async {
    final store = storeWith(shotsData());
    await open(tester, Routes.bean('b1'), store: store);

    await openMenuOf(tester, '18,0 g → 36,0 g · 28 s');
    await tester.tap(find.text(ptText.referenceUse));
    await tester.pumpAndSettle();

    expect(find.text(ptText.referenceMarked), findsOneWidget);
    expect(referenceOf(store, 'b1'), 's1');
    expect(find.text('18 g → 36 g em 28 s'), findsOneWidget);

    await tester.tap(find.text(ptText.actionUndo));
    await tester.pumpAndSettle();
    expect(referenceOf(store, 'b1'), 's2');
  });

  testWidgets('o aviso com Desfazer some sozinho', (tester) async {
    await open(tester, Routes.bean('b1'));

    await openMenuOf(tester, '18,0 g → 36,0 g · 28 s');
    await tester.tap(find.text(ptText.referenceUse));
    await tester.pumpAndSettle();
    expect(find.text(ptText.referenceMarked), findsOneWidget);

    // A duração padrão do aviso é de 4 s.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(ptText.referenceMarked), findsNothing);
  });

  testWidgets('deixar de ser referência: o grão fica com a dica', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await open(tester, Routes.bean('b1'), store: store);

    await tester.ensureVisible(find.text('18,5 g → 38,0 g · 24 s'));
    await tester.pumpAndSettle();
    await openMenuOf(tester, '18,5 g → 38,0 g · 24 s');
    expect(find.text(ptText.referenceUse), findsNothing);
    await tester.tap(find.text(ptText.referenceUnset));
    await tester.pumpAndSettle();

    expect(find.text(ptText.referenceRemoved), findsOneWidget);
    expect(referenceOf(store, 'b1'), isNull);
    expect(find.byType(ReferenceCard), findsNothing);
    expect(
      find.textContaining(ptText.referenceHint, findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('marcar que falha: avisa e não troca', (tester) async {
    await open(
      tester,
      Routes.bean('b1'),
      store: FailingLocalStore(storeWith(shotsData()).raw),
    );

    await openMenuOf(tester, '18,0 g → 36,0 g · 28 s');
    await tester.tap(find.text(ptText.referenceUse));
    await tester.pumpAndSettle();

    expect(find.text(ptText.saveError), findsOneWidget);
    expect(find.text(ptText.referenceMarked), findsNothing);
  });

  testWidgets('grão sem extrações: nem cartão nem dica', (tester) async {
    await open(tester, Routes.bean('b2'));

    expect(find.byType(ReferenceCard), findsNothing);
    expect(
      find.textContaining(ptText.referenceHint, findRichText: true),
      findsNothing,
    );
  });

  testWidgets('a lista de grãos marca a referência com a estrela', (
    tester,
  ) async {
    await open(tester, Routes.home);

    final card = find.ancestor(
      of: find.text('Mantiqueira'),
      matching: find.byType(BeanCard),
    );
    // Só a estrela: a receita fica no detalhe do grão (v1.0.1).
    expect(find.descendant(of: card, matching: find.text('★')), findsOneWidget);
    expect(find.text('18,5 g → 38 g em 24 s'), findsNothing);
    expect(find.text('★'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(RegExp(ptText.labelHasReference)),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Repetir de uma extração de outro grão é ignorado', (
    tester,
  ) async {
    await open(tester, Routes.newShot('b2', from: 's1'));

    // O Cerrado não tem extrações: começa vazio, sem aviso.
    expect(find.text(ptText.shotPrefilledReference), findsNothing);
    expect(find.textContaining('Preenchido'), findsNothing);
  });

  testWidgets(
    'a partir de uma extração que não é a referência: o aviso comum',
    (tester) async {
      await open(tester, Routes.newShot('b1', from: 's3'));

      expect(find.text(ptText.shotPrefilled('25/11, 08:40')), findsOneWidget);
      expect(recipeValue(tester, ptText.shotDoseLabel), '18,0');
      await untimed(tester);
      expect(find.text(ptText.shotTimeLast(33)), findsOneWidget);
    },
  );

  testWidgets('em tela larga e em inglês', (tester) async {
    await open(
      tester,
      Routes.bean('b1'),
      locales: const [english],
      size: expandedSize,
    );

    expect(
      find.text(enText.referenceTitleMethod(enText.methodEspresso)),
      findsOneWidget,
    );
    expect(find.text('18.5 g → 38 g in 24 s'), findsWidgets);
    expect(find.text(enText.referenceRepeat), findsOneWidget);
  });
}
