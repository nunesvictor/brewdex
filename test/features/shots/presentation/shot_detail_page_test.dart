import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/stamp.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/shots/presentation/shot_form_page.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/tasting/domain/balance.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/balance_slider.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> open(
  WidgetTester tester,
  String location, {
  MemoryLocalStore? store,
  BrewData? data,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(data ?? shotsData()),
  location: location,
  locales: locales,
  size: size,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// O valor (ou o que vem depois dele) da linha [label] do detalhe (#147).
Finder row(String label, String value) => find.descendant(
  of: find.widgetWithText(RecipeRow, label),
  matching: find.text(value),
);

BrewData change(String id, Shot Function(Shot shot) edit) {
  final data = shotsData();
  return data.copyWith(
    shots: [
      for (final s in data.shots)
        if (s.id == id) edit(s) else s,
    ],
  );
}

void main() {
  testWidgets('tocar no cartão abre a extração inteira (#87)', (tester) async {
    await open(tester, Routes.bean('b1'));
    await tap(tester, find.textContaining('Kingrinder K6 · Regulagem 12'));

    expect(find.byType(ShotDetailPage), findsOneWidget);
    // O alto (#147): quando e o método, a receita grande e o carimbo.
    expect(find.text('HOJE, 09:05 · ESPRESSO'), findsOneWidget);
    expect(find.text('18 g → 36 g'), findsOneWidget);
    expect(find.byType(Stamp), findsOneWidget);
    // A receita em linhas, com a proporção e o alvo ao lado.
    expect(row(ptText.shotYieldLabel, 'g · 1:2,0'), findsOneWidget);
    expect(row(ptText.shotTimeLabel, '28'), findsOneWidget);
    expect(row(ptText.shotGrindLabel, '12'), findsOneWidget);
    expect(row(ptText.shotGrindLabel, 'Kingrinder K6'), findsOneWidget);
    expect(row(ptText.shotBasketTitle, '—'), findsOneWidget);
    expect(row(ptText.shotDetailTemperature, '93'), findsOneWidget);
    // Sem acidez nem amargor, sem equilíbrio.
    expect(find.byType(BalanceSlider), findsNothing);
    // O comentário inteiro, e o Editar da avaliação.
    expect(find.text('Doce, um pouco ácido no fim'), findsOneWidget);
    expect(find.text(ptText.actionEdit), findsOneWidget);
    expect(find.byType(ReferenceBadge), findsNothing);

    await tap(tester, find.text(ptText.actionEdit));
    expect(find.byType(ShotTastingPage), findsOneWidget);
  });

  testWidgets('a referência, ainda sem avaliação: o selo e Avaliar', (
    tester,
  ) async {
    await open(tester, Routes.shot('b1', 's2'));

    expect(find.byType(ReferenceBadge), findsOneWidget);
    expect(row(ptText.shotGrindLabel, '—'), findsOneWidget);
    expect(row(ptText.shotDetailTemperature, '—'), findsOneWidget);
    expect(find.text(ptText.shotUntasted), findsOneWidget);
    expect(find.text(ptText.tasteAcidity), findsNothing);

    await tap(tester, find.text(ptText.shotTaste));
    expect(find.byType(ShotTastingPage), findsOneWidget);
  });

  testWidgets('degustação, filtro e a dica de dial-in', (tester) async {
    final data = change(
      's3',
      (s) => s.copyWith(
        timeSeconds: 20,
        acidity: TasteLevel.high,
        body: TasteLevel.low,
        flavors: ['citrus'],
        basketSize: BasketSize.oneCup,
        basketWall: BasketWall.singleWall,
        grinderId: 'sumiu',
      ),
    );
    await open(tester, Routes.shot('b1', 's3'), data: data);

    // A acidez no equilíbrio desenhado; o corpo em palavras.
    expect(
      tester.widget<BalanceSlider>(find.byType(BalanceSlider)).value,
      Balance.sour,
    );
    expect(find.text(ptText.bodyLow), findsOneWidget);
    expect(find.widgetWithText(Chip, ptText.flavorCitrus), findsOneWidget);
    expect(
      row(ptText.shotBasketTitle, '1 xícara, parede simples'),
      findsOneWidget,
    );
    // Um moedor apagado não tem nome.
    expect(find.text('Kingrinder K6'), findsNothing);
    expect(find.byType(DialInTipBox), findsOneWidget);
  });

  testWidgets('pó de pacote no coado: sem moedor, regulagem nem filtro', (
    tester,
  ) async {
    final base = change('s1', (s) => s.copyWith(method: BrewMethod.pourOver));
    final data = base.copyWith(
      beans: [for (final b in base.beans) b.copyWith(ground: true)],
    );
    await open(tester, Routes.shot('b1', 's1'), data: data);

    expect(find.text('HOJE, 09:05 · COADO'), findsOneWidget);
    expect(find.text(ptText.shotGrindLabel), findsNothing);
    expect(find.text(ptText.shotBasketTitle), findsNothing);
    expect(row(ptText.shotWaterLabel, 'g · 1:2,0'), findsOneWidget);
    expect(row(ptText.shotTimeLabel, '0:28'), findsOneWidget);
    expect(row(ptText.shotDetailTemperature, '93'), findsOneWidget);
  });

  testWidgets('excluir pelo ⋯ volta ao grão', (tester) async {
    final store = storeWith(shotsData());
    await open(tester, Routes.shot('b1', 's1'), store: store);

    await tap(tester, find.byTooltip(ptText.shotActions));
    expect(find.text(ptText.shotEditBrew), findsOneWidget);
    await tap(tester, find.text(ptText.actionDelete));
    await tap(tester, find.text(ptText.actionDelete).last);

    expect(shotById(savedData(store), 's1'), isNull);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('cancelar a exclusão fica no detalhe', (tester) async {
    final store = storeWith(shotsData());
    await open(tester, Routes.shot('b1', 's1'), store: store);

    await tap(tester, find.byTooltip(ptText.shotActions));
    await tap(tester, find.text(ptText.actionDelete));
    await tap(tester, find.text(ptText.actionCancel));

    expect(store.writes, 0);
    expect(find.byType(ShotDetailPage), findsOneWidget);
  });

  testWidgets('extração de outro grão, ou que não existe', (tester) async {
    await open(tester, Routes.shot('b2', 's1'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);

    await open(tester, Routes.shot('nada', 's1'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);
  });

  testWidgets('em inglês e na tela larga', (tester) async {
    await open(
      tester,
      Routes.shot('b1', 's1'),
      locales: const [english],
      size: expandedSize,
    );

    expect(find.text(enText.shotRecipeTitle.toUpperCase()), findsOneWidget);
    expect(find.text(enText.shotHowItWent.toUpperCase()), findsOneWidget);
    expect(find.text('Temperature'), findsOneWidget);
  });

  testWidgets('Repetir abre uma nova com esta receita (#147)', (tester) async {
    await open(tester, Routes.shot('b1', 's3'));

    await tap(tester, find.text(ptText.referenceRepeat));

    expect(find.byType(ShotFormPage), findsOneWidget);
  });

  testWidgets('a prensa: a infusão, e o grão arquivado não repete', (
    tester,
  ) async {
    final base = change(
      's1',
      (s) => s.copyWith(
        method: BrewMethod.frenchPress,
        sweetness: TasteLevel.high,
        bitterness: TasteLevel.high,
      ),
    );
    final data = base.copyWith(
      beans: [for (final b in base.beans) b.copyWith(archived: true)],
    );
    await open(tester, Routes.shot('b1', 's1'), data: data);

    expect(
      row(ptText.shotSteepLabel, ptText.timerTarget('4:00–5:00')),
      findsOneWidget,
    );
    expect(find.text(ptText.sweetnessHigh), findsOneWidget);
    expect(tester.widget<BigButton>(find.byType(BigButton)).onPressed, isNull);
  });
}
