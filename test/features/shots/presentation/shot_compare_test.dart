import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/dial.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:brewdex/features/shots/presentation/shot_compare_page.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

/// s1 avaliada e com sabores; s2 a referência; s3 sem avaliação.
BrewData compareData() {
  final data = shotsData();
  return data.copyWith(
    shots: [
      for (final shot in data.shots)
        if (shot.id == 's1')
          shot.copyWith(
            acidity: TasteLevel.high,
            flavors: ['citrus'],
            basketSize: BasketSize.oneCup,
            basketWall: BasketWall.doubleWall,
          )
        else if (shot.id == 's2')
          shot.copyWith(rating: 4, temperatureC: 92)
        else
          shot,
    ],
  );
}

Future<void> open(
  WidgetTester tester,
  String location, {
  BrewData? data,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: storeWith(data ?? compareData()),
  location: location,
  size: size,
  locales: locales,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

/// O valor [text] tem o ponto dourado ao lado (o que mudou, #147)?
bool highlighted(WidgetTester tester, String text) => find
    .descendant(
      of: find.ancestor(of: find.text(text), matching: find.byType(Row)).first,
      matching: find.byType(ChangedDot),
    )
    .evaluate()
    .isNotEmpty;

void main() {
  group('as linhas', () {
    final data = compareData();
    final bean = data.beans.first;
    final s1 = data.shots[0];
    final s2 = data.shots[1];

    test('receita, preparo, bebida e avaliação, sem os comentários', () {
      final rows = compareRows(enText, data, bean, s1, s2);

      expect(rows.map((r) => r.label), [
        'Dose',
        'Yield',
        'Time',
        'Ratio',
        enText.shotGrinderLabel,
        enText.shotGrindLabel,
        enText.shotBasketTitle,
        enText.shotDetailTemperature,
        enText.shotDrinkLabel,
        enText.compareRating,
        enText.tasteAcidity,
        enText.tasteSweetness,
        enText.tasteBitterness,
        enText.tasteBody,
        enText.flavorsLabel,
      ]);
      expect(rows[0], (
        label: 'Dose',
        a: '18.0 g',
        b: '18.5 g',
        aNote: null,
        bNote: null,
      ));
      expect(rows[2], (
        label: 'Time',
        a: '28 s',
        b: '24 s',
        aNote: null,
        bNote: null,
      ));
      expect(rows[4].b, 'Comandante');
      expect(rows[6], (
        label: enText.shotBasketTitle,
        a:
            '${enText.basketOneCup}, '
            '${enText.basketDoubleWallShort}',
        b: '—',
        aNote: null,
        bNote: null,
      ));
      expect(rows[7].b, '92 °C');
      expect(rows[8].a, enText.drinkNone);
      expect(rows[9], (
        label: enText.compareRating,
        a: '★★★★☆',
        b: '★★★★☆',
        aNote: null,
        bNote: null,
      ));
      expect(rows.last.a, enText.flavorCitrus);
      expect(rows.last.b, '—');
    });

    test('no coado de pó de pacote: sem moedor, filtro nem bebida', () {
      final pourOver = Shot(
        id: 'p1',
        beanId: 'b1',
        method: BrewMethod.pourOver,
        doseGrams: 30,
        yieldGrams: 480,
        timeSeconds: 210,
        createdAt: fixtureDate,
      );
      final rows = compareRows(
        ptText,
        data,
        bean.copyWith(ground: true),
        pourOver,
        pourOver.copyWith(id: 'p2', timeSeconds: null),
      );

      expect(
        rows.map((r) => r.label),
        isNot(contains(ptText.shotGrinderLabel)),
      );
      expect(rows.map((r) => r.label), isNot(contains(ptText.shotDrinkLabel)));
      expect(rows.first.label, ptText.pourOverDoseLabel);
      expect(rows[1].label, ptText.pourOverWaterLabel);
      expect(rows[2], (
        label: ptText.shotTimeLabel,
        a: '3:30',
        b: '—',
        aNote: null,
        bNote: null,
      ));
    });

    test('com leite em uma delas, o leite e a espuma entram', () {
      final withMilk = data.copyWith(
        milks: [
          Milk(id: 'm1', name: 'Italac integral', createdAt: fixtureDate),
        ],
      );
      final latte = s1.copyWith(
        drink: Drink.latte,
        milkId: 'm1',
        milkAmount: 200,
        foam: Foam.creamy,
      );
      final rows = compareRows(ptText, withMilk, bean, latte, s2);
      String value(String label, {bool b = false}) {
        final row = rows.firstWhere((r) => r.label == label);
        return b ? row.b : row.a;
      }

      expect(value(ptText.shotDrinkLabel), ptText.drinkLatte);
      expect(value(ptText.shotMilkLabel), '200 ml · Italac integral');
      expect(value(ptText.shotMilkLabel, b: true), '—');
      expect(value(ptText.shotFoamLabel), ptText.foamCreamy);
      expect(value(ptText.shotFoamLabel, b: true), '—');
    });

    test('o leite leva embaixo o tipo e o "sem lactose" (#123)', () {
      final milks = data.copyWith(
        milks: [
          Milk(
            id: 'm1',
            name: 'Ninho',
            kind: MilkKind.whole,
            lactoseFree: true,
            createdAt: fixtureDate,
          ),
          Milk(id: 'm2', name: 'Italac', createdAt: fixtureDate),
        ],
      );
      final rows = compareRows(
        enText,
        milks,
        bean,
        s1.copyWith(drink: Drink.latte, milkId: 'm1'),
        s2.copyWith(drink: Drink.latte, milkId: 'm2'),
      );
      final row = rows.firstWhere((r) => r.label == enText.shotMilkLabel);

      expect(row.a, 'Ninho');
      expect(row.aNote, 'whole, lactose-free');
      expect(row.b, 'Italac');
      expect(row.bNote, isNull);
    });

    test('estrelas em texto', () {
      expect(starsText(null), '—');
      expect(starsText(3), '★★★☆☆');
    });
  });

  testWidgets('do detalhe: escolher a outra e ver o que mudou', (tester) async {
    await open(tester, Routes.shot('b1', 's1'));
    await tester.ensureVisible(find.text(ptText.shotCompare));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.shotCompare));
    await tester.pumpAndSettle();

    expect(find.text(ptText.compareWith), findsOneWidget);
    final sheet = find.byType(BottomSheet);
    // A referência primeiro; s3, sem avaliação.
    final tiles = tester
        .widgetList<ListTile>(
          find.descendant(of: sheet, matching: find.byType(ListTile)),
        )
        .map((t) => (t.subtitle! as Text).data!)
        .toList();
    expect(tiles, hasLength(2));
    expect(tiles.first, startsWith('${ptText.referenceBadge} · ★★★★☆'));
    expect(tiles.last, contains(ptText.shotUntasted));
    await tester.tap(find.textContaining(ptText.referenceBadge).last);
    await tester.pumpAndSettle();

    expect(find.byType(ShotComparePage), findsOneWidget);
    expect(
      find.text(ptText.compareThis('hoje, 09:05').toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.textContaining('★ ${ptText.referenceBadge.toUpperCase()}'),
      findsOneWidget,
    );
    // Dose 18,0 × 18,5: muda; nota igual: não muda.
    expect(highlighted(tester, '18,0 g'), isTrue);
    expect(find.text('★★★★☆'), findsNWidgets(2));
    expect(highlighted(tester, ptText.drinkNone), isFalse);

    // Voltar leva ao detalhe.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ShotDetailPage), findsOneWidget);
  });

  testWidgets('fechar a lista não abre a comparação', (tester) async {
    await open(tester, Routes.shot('b1', 's1'));
    await tester.ensureVisible(find.text(ptText.shotCompare));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.shotCompare));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();

    expect(find.byType(ShotComparePage), findsNothing);
  });

  testWidgets('trocar a outra: "A anterior" e a sem avaliação', (tester) async {
    await open(tester, Routes.compareShots('b1', 's2', 's1'));
    expect(
      find.text(ptText.compareThis('ontem, 09:10').toUpperCase()),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text(ptText.compareSwap));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.compareSwap));
    await tester.pumpAndSettle();
    expect(find.textContaining(ptText.comparePrevious), findsOneWidget);
    await tester.tap(find.textContaining(ptText.comparePrevious));
    await tester.pumpAndSettle();

    expect(
      appRouter(tester).routerDelegate.currentConfiguration.uri.path,
      Routes.compareShots('b1', 's2', 's3'),
    );

    // Trocar e fechar fica onde estava.
    await tester.ensureVisible(find.text(ptText.compareSwap));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.compareSwap));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(
      appRouter(tester).routerDelegate.currentConfiguration.uri.path,
      Routes.compareShots('b1', 's2', 's3'),
    );
  });

  testWidgets('sem outra do mesmo método, sem o botão', (tester) async {
    final data = compareData();
    await open(
      tester,
      Routes.shot('b1', 's1'),
      data: data.copyWith(shots: [data.shots.first]),
    );

    expect(find.byType(ShotDetailPage), findsOneWidget);
    expect(find.text(ptText.shotCompare), findsNothing);
  });

  testWidgets('extração que não existe, ou a mesma dos dois lados', (
    tester,
  ) async {
    await open(tester, Routes.compareShots('b1', 's1', 'x'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);

    await open(tester, Routes.compareShots('b1', 's1', 's1'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);
  });

  testWidgets(
    'o leite com o tipo embaixo, mesmo nome e tipo diferente (#123)',
    (tester) async {
      final data = compareData();
      Milk ninho(String id, {bool lactoseFree = false}) => Milk(
        id: id,
        name: 'Ninho',
        kind: MilkKind.whole,
        lactoseFree: lactoseFree,
        createdAt: fixtureDate,
      );
      await open(
        tester,
        Routes.compareShots('b1', 's1', 's2'),
        data: data.copyWith(
          milks: [ninho('m1', lactoseFree: true), ninho('m2')],
          shots: [
            for (final shot in data.shots)
              switch (shot.id) {
                's1' => shot.copyWith(drink: Drink.latte, milkId: 'm1'),
                's2' => shot.copyWith(drink: Drink.latte, milkId: 'm2'),
                _ => shot,
              },
          ],
        ),
      );

      expect(find.text('integral, sem lactose'), findsOneWidget);
      expect(find.text('integral'), findsOneWidget);
      // O nome é o mesmo, mas o leite mudou: o destaque vem pela nota.
      expect(highlighted(tester, 'integral, sem lactose'), isTrue);
    },
  );

  testWidgets('em tela larga e em inglês', (tester) async {
    await open(
      tester,
      Routes.compareShots('b1', 's1', 's2'),
      size: expandedSize,
      locales: const [english],
    );

    expect(find.text(enText.shotCompare), findsOneWidget);
    expect(
      find.text('${enText.compareChangedHint} ${enText.compareNotesHint}'),
      findsOneWidget,
    );
    expect(
      find.text('${bean(compareData()).name} · ${enText.methodEspresso}'),
      findsOneWidget,
    );
  });
}

Bean bean(BrewData data) => data.beans.first;
