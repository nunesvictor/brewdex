import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openTasting(
  WidgetTester tester, {
  MemoryLocalStore? store,
  String location = '/beans/b1/shots/s1/taste',
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(shotsData()),
  location: location,
  locales: locales,
  size: size,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  testWidgets('abre com a avaliação que a extração já tem (#88)', (
    tester,
  ) async {
    await openTasting(tester);

    expect(find.text(ptText.tastingPageTitle), findsOneWidget);
    // Qual xícara: a receita e quando.
    expect(find.text('18,0 g → 36,0 g · 28 s · hoje, 09:05'), findsOneWidget);
    expect(
      tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.star).last,
      ),
      isNotNull,
    );
    expect(
      tester.widget<TextField>(field(ptText.shotNotesLabel)).controller!.text,
      'Doce, um pouco ácido no fim',
    );
  });

  testWidgets('tocar na estrela escolhida tira a nota; o comentário muda', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openTasting(tester, store: store);

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(4)));
    await tester.pump();
    await tester.enterText(field(ptText.shotNotesLabel), '  Equilibrado ');
    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();

    final shot = shotById(savedData(store), 's1')!;
    expect(shot.rating, isNull);
    expect(shot.notes, 'Equilibrado');
    // O preparo não muda.
    expect(shot.doseGrams, 18);
    expect(find.byType(BeanDetailPane), findsOneWidget);
    expect(find.text('Equilibrado'), findsOneWidget);
  });

  testWidgets('a nota de uma sem avaliação; o cartão deixa de pedir', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openTasting(
      tester,
      store: store,
      location: Routes.tasteShot('b1', 's2'),
    );

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(3)));
    await tester.pump();
    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();

    expect(shotById(savedData(store), 's2')!.rating, 3);
    expect(find.text(ptText.shotTaste), findsOneWidget);
  });

  testWidgets('fechar não salva', (tester) async {
    final store = storeWith(shotsData());
    await openTasting(tester, store: store);

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(2)));
    await tester.pump();
    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();

    expect(store.writes, 0);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('extração de outro grão, ou que não existe', (tester) async {
    await openTasting(tester, location: Routes.tasteShot('b2', 's1'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);

    await openTasting(tester, location: Routes.tasteShot('b1', 'nada'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);
  });

  testWidgets('em inglês e na tela larga', (tester) async {
    await openTasting(tester, locales: const [english], size: expandedSize);

    expect(find.text('Rate'), findsOneWidget);
    expect(find.text('Comment'), findsOneWidget);
  });
}
