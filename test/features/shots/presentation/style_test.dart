import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

/// [shotsData] com a s1 (a mais recente do b1) em [style].
BrewData styled(EspressoStyle? style) {
  final data = shotsData();
  return data.copyWith(
    shots: [
      for (final shot in data.shots)
        switch (shot.id) {
          's1' => shot.copyWith(style: style),
          _ => shot,
        },
    ],
  );
}

Future<MemoryLocalStore> open(
  WidgetTester tester,
  String location, {
  BrewData? data,
  List<Locale> locales = const [portuguese],
}) async {
  final store = storeWith(data ?? shotsData());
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

/// O estilo marcado nos botões.
Set<EspressoStyle> selectedStyle(WidgetTester tester) => tester
    .widget<SegmentedButton<EspressoStyle>>(
      find.byType(SegmentedButton<EspressoStyle>),
    )
    .selected;

Finder ratioWith(String text) => find.textContaining(text, findRichText: true);

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

void main() {
  group('no preparo (#131)', () {
    testWidgets('começa no normal; o alvo acompanha o estilo e é salvo', (
      tester,
    ) async {
      final store = await open(tester, Routes.newShot('b1'));

      expect(find.text(ptText.shotStyleLabel), findsOneWidget);
      expect(selectedStyle(tester), {EspressoStyle.normal});
      expect(ratioWith(ptText.shotRatioTarget('1:1,8–1:2,5')), findsOneWidget);

      await tester.tap(find.text(ptText.styleRistretto));
      await tester.pumpAndSettle();
      expect(ratioWith(ptText.shotRatioTarget('1:1–1:1,5')), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotTimeLabel),
        '25',
      );
      await save(tester);

      final saved = savedData(store).shots.firstWhere((s) => s.id == 'novo');
      expect(saved.style, EspressoStyle.ristretto);
    });

    testWidgets('a nova vem no estilo da anterior; o normal fica vazio', (
      tester,
    ) async {
      final store = await open(
        tester,
        Routes.newShot('b1'),
        data: styled(EspressoStyle.lungo),
      );
      expect(selectedStyle(tester), {EspressoStyle.lungo});

      await tester.tap(find.text(ptText.styleNormal));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, ptText.shotTimeLabel),
        '28',
      );
      await save(tester);

      final saved = savedData(store).shots.firstWhere((s) => s.id == 'novo');
      expect(saved.style, isNull);
    });
  });

  testWidgets('no detalhe e na lista, quando não é o normal', (tester) async {
    await open(
      tester,
      Routes.shot('b1', 's1'),
      data: styled(EspressoStyle.lungo),
    );
    // Ao lado da proporção e na linha do preparo.
    expect(find.text(ptText.styleLungo), findsNWidgets(2));
    expect(find.text(ptText.shotStyleLabel), findsOneWidget);

    appRouter(tester).go(Routes.bean('b1'));
    await tester.pumpAndSettle();
    expect(find.text(ptText.styleLungo), findsOneWidget);
  });

  testWidgets('o normal não aparece no detalhe', (tester) async {
    await open(tester, Routes.shot('b1', 's1'));

    expect(find.text(ptText.shotStyleLabel), findsNothing);
    expect(find.text(ptText.styleNormal), findsNothing);
  });

  test('na comparação, só quando uma delas não é a normal', () {
    final data = styled(EspressoStyle.ristretto);
    final bean = data.beans.first;
    final [s1, s2, s3] = data.shots;

    final rows = compareRows(enText, data, bean, s1, s2);
    final row = rows.firstWhere((r) => r.label == enText.shotStyleLabel);
    expect((row.a, row.b), (enText.styleRistretto, enText.styleNormal));

    expect(
      compareRows(enText, data, bean, s2, s3).map((r) => r.label),
      isNot(contains(enText.shotStyleLabel)),
    );
  });
}
