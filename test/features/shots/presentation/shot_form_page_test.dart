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

Finder field(String label) => find.widgetWithText(TextField, label);

/// O texto do campo [label].
String valueOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('nova: preenchida com a última extração, só com o preparo', (
    tester,
  ) async {
    await openForm(tester);

    expect(find.text(ptText.shotPrefilled('hoje, 09:05')), findsOneWidget);
    expect(valueOf(tester, ptText.shotDoseLabel), '18,0');
    expect(valueOf(tester, ptText.shotYieldLabel), '36,0');
    // O tempo é resultado: vem vazio, com o da última como dica (#28).
    expect(valueOf(tester, ptText.shotTimeLabel), '');
    expect(find.text(ptText.shotTimeLast(28)), findsOneWidget);
    expect(valueOf(tester, ptText.shotGrindLabel), '12');
    expect(valueOf(tester, ptText.shotTemperatureLabel), '93');
    // A avaliação vem depois, numa tela própria (#88).
    expect(field(ptText.shotNotesLabel), findsNothing);
    expect(find.byTooltip(ptText.shotRatingLabel(5)), findsNothing);
    expect(find.text(ptText.tastingTitle, findRichText: true), findsNothing);
    expect(find.textContaining('1:2,0', findRichText: true), findsOneWidget);
    expect(find.text('Kingrinder K6'), findsOneWidget);
  });

  testWidgets('os botões −/+ andam 0,1 g e 1 s; a proporção acompanha', (
    tester,
  ) async {
    await openForm(tester);

    await tester.tap(find.byTooltip(ptText.shotDoseMore));
    await tester.tap(find.byTooltip(ptText.shotDoseMore));
    await tester.tap(find.byTooltip(ptText.shotDoseLess));
    await tester.tap(find.byTooltip(ptText.shotYieldMore));
    await tester.tap(find.byTooltip(ptText.shotYieldLess));
    await tester.tap(find.byTooltip(ptText.shotYieldLess));
    await tester.tap(find.byTooltip(ptText.shotTimeMore));
    await tester.tap(find.byTooltip(ptText.shotTimeMore));
    await tester.tap(find.byTooltip(ptText.shotTimeLess));
    await tester.pump();

    expect(valueOf(tester, ptText.shotDoseLabel), '18,1');
    expect(valueOf(tester, ptText.shotYieldLabel), '35,9');
    expect(valueOf(tester, ptText.shotTimeLabel), '29');
    expect(find.textContaining('1:2,0', findRichText: true), findsOneWidget);

    // Digitar também atualiza a proporção, com vírgula ou ponto.
    await tester.enterText(field(ptText.shotYieldLabel), '40.0');
    await tester.pump();
    expect(find.textContaining('1:2,2', findRichText: true), findsOneWidget);
  });

  testWidgets('os botões não deixam passar de zero', (tester) async {
    await openForm(tester, location: Routes.newShot('b2'));

    // Primeira do grão: vazio, a proporção ainda não existe.
    expect(find.textContaining('—', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip(ptText.shotDoseLess));
    await tester.tap(find.byTooltip(ptText.shotTimeLess));
    await tester.pump();

    expect(valueOf(tester, ptText.shotDoseLabel), '0,0');
    expect(valueOf(tester, ptText.shotTimeLabel), '0');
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

  testWidgets('com o tempo vazio, o −/+ parte do tempo da última', (
    tester,
  ) async {
    await openForm(tester);

    await tester.tap(find.byTooltip(ptText.shotTimeLess));
    await tester.pump();
    expect(valueOf(tester, ptText.shotTimeLabel), '27');

    await tester.enterText(field(ptText.shotTimeLabel), '');
    await tester.tap(find.byTooltip(ptText.shotTimeMore));
    await tester.pump();
    expect(valueOf(tester, ptText.shotTimeLabel), '29');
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

    await tester.enterText(field(ptText.shotTemperatureLabel), '120');
    await save(tester);

    expect(find.text(ptText.shotTemperatureError(70, 100)), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('salva a nova com moedor e volta ao grão, pedindo a avaliação', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await tester.tap(find.text('Kingrinder K6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comandante').last);
    await tester.pumpAndSettle();
    await tester.enterText(field(ptText.shotGrindLabel), '13');
    // O filtro (#33): a anterior não tinha, então começa sem escolha.
    await tester.ensureVisible(find.text(ptText.basketDoubleWall));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.basketTwoCups));
    await tester.tap(find.text(ptText.basketDoubleWall));
    await tester.pump();
    await tester.enterText(field(ptText.shotTimeLabel), '27');
    await save(tester);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.beanId, 'b1');
    expect(shot.doseGrams, 18);
    expect(shot.grinderId, 'g2');
    expect(shot.grindSetting, '13');
    expect(shot.rating, isNull);
    expect(shot.notes, isNull);
    expect(shot.basketSize, BasketSize.twoCups);
    expect(shot.basketWall, BasketWall.doubleWall);
    expect(find.byType(BeanDetailPane), findsOneWidget);
    // O cartão mostra só o que mudou em relação à referência, s2 (#87).
    expect(
      find.text('Regulagem 13 · 2 xícaras · Parede dupla · 93 °C'),
      findsOneWidget,
    );
    // Sem avaliação: o aviso e o cartão levam até ela (#88).
    expect(find.text(ptText.shotSavedTasteLater), findsOneWidget);
    expect(find.text('hoje, 10:00 · ${ptText.shotUntasted}'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, ptText.shotTaste));
    await tester.pumpAndSettle();
    expect(find.text(ptText.tastingPageTitle), findsOneWidget);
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

    SegmentedButton<T> segmented<T>() =>
        tester.widget<SegmentedButton<T>>(find.byType(SegmentedButton<T>));
    expect(segmented<BasketSize>().selected, {BasketSize.oneCup});
    expect(segmented<BasketWall>().selected, {BasketWall.singleWall});

    await tester.tap(find.text(ptText.basketOneCup));
    await tester.pump();
    expect(segmented<BasketSize>().selected, isEmpty);
    await tester.enterText(field(ptText.shotTimeLabel), '27');
    await save(tester);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.basketSize, isNull);
    expect(shot.basketWall, BasketWall.singleWall);
  });

  testWidgets('pode escolher "sem moedor"', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store);

    await tester.tap(find.text('Kingrinder K6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.shotGrinderNone).last);
    await tester.pumpAndSettle();
    await tester.enterText(field(ptText.shotTimeLabel), '27');
    await save(tester);

    expect(shotById(savedData(store), 'novo')!.grinderId, isNull);
  });

  testWidgets('edita a extração, sem aviso de preenchimento', (tester) async {
    final store = storeWith(shotsData());
    await openForm(tester, store: store, location: Routes.editShot('b1', 's2'));

    expect(find.text(ptText.shotEditTitle), findsOneWidget);
    expect(find.textContaining('Preenchido'), findsNothing);
    expect(valueOf(tester, ptText.shotDoseLabel), '18,5');
    await tester.enterText(field(ptText.shotTimeLabel), '26');
    await save(tester);

    expect(shotById(savedData(store), 's2')!.timeSeconds, 26);
  });

  testWidgets('com um moedor só: sem lista, e ele é o usado', (tester) async {
    final store = storeWith(
      shotsData(
        grinders: [
          Grinder(id: 'g1', name: 'Kingrinder K6', createdAt: fixtureDate),
        ],
      ),
    );
    // A última do Mantiqueira não tem moedor: mesmo assim, vale o único.
    await openForm(tester, store: store, location: Routes.newShot('b2'));

    expect(find.byType(DropdownButtonFormField<String?>), findsNothing);
    expect(field(ptText.shotGrindOn('Kingrinder K6')), findsOneWidget);
    await tester.enterText(field(ptText.shotDoseLabel), '18');
    await tester.enterText(field(ptText.shotYieldLabel), '36');
    await tester.enterText(field(ptText.shotTimeLabel), '28');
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

    expect(field(ptText.shotGrindLabel), findsOneWidget);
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

    await tester.enterText(field(ptText.shotTimeLabel), '27');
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
    expect(find.text(enText.shotBasketTitle), findsOneWidget);
    expect(find.text(enText.basketSingleWall), findsOneWidget);
    expect(find.text(enText.shotBasketHint), findsOneWidget);
  });
}
