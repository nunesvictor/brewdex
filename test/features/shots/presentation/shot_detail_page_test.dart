import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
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

/// O valor da linha [label] do detalhe.
Finder row(String label, String value) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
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
    await tap(tester, find.text('Kingrinder K6 · Regulagem 12 · 93 °C'));

    expect(find.byType(ShotDetailPage), findsOneWidget);
    expect(find.text('Mantiqueira · Espresso · hoje, 09:05'), findsOneWidget);
    expect(find.text('18,0 g → 36,0 g · 28 s'), findsOneWidget);
    expect(find.text('${ptText.shotRatioLabel} 1:2,0'), findsOneWidget);
    expect(row(ptText.shotGrinderLabel, 'Kingrinder K6'), findsOneWidget);
    expect(row(ptText.shotGrindLabel, '12'), findsOneWidget);
    expect(row(ptText.shotBasketTitle, '—'), findsOneWidget);
    expect(row(ptText.shotDetailTemperature, '93 °C'), findsOneWidget);
    expect(row(ptText.tasteAcidity, '—'), findsOneWidget);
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

    expect(row(ptText.tasteAcidity, ptText.tasteLevelHigh), findsOneWidget);
    expect(row(ptText.tasteBody, ptText.tasteBodyLight), findsOneWidget);
    expect(find.widgetWithText(Chip, ptText.flavorCitrus), findsOneWidget);
    expect(
      row(ptText.shotBasketTitle, '1 xícara, parede simples'),
      findsOneWidget,
    );
    // Um moedor apagado não tem nome.
    expect(row(ptText.shotGrinderLabel, '—'), findsOneWidget);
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

    expect(find.text('Mantiqueira · Coado · hoje, 09:05'), findsOneWidget);
    expect(find.text(ptText.shotGrinderLabel), findsNothing);
    expect(find.text(ptText.shotGrindLabel), findsNothing);
    expect(find.text(ptText.shotBasketTitle), findsNothing);
    expect(row(ptText.shotDetailTemperature, '93 °C'), findsOneWidget);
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

    expect(find.text('BREW'), findsOneWidget);
    expect(find.text('RATING'), findsOneWidget);
    expect(find.text('Temperature'), findsOneWidget);
  });
}
