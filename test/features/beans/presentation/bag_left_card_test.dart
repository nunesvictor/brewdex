import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/presentation/bag_left_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/helpers.dart';

Future<void> pumpCard(
  WidgetTester tester,
  BagLeft left, {
  VoidCallback? onArchive,
  Locale locale = portuguese,
}) => pumpWidgetApp(
  tester,
  Scaffold(
    body: BagLeftCard(left: left, onArchive: onArchive),
  ),
  locale: locale,
);

void main() {
  testWidgets('quanto resta, de quanto, e quantas doses', (tester) async {
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 160.4, doseGrams: 15),
    );

    expect(find.text('Restam ~160 g'), findsOneWidget);
    expect(find.text('de 250 g'), findsOneWidget);
    expect(find.text('~10 doses de 15 g'), findsOneWidget);
    expect(find.text(ptText.bagEmpty), findsNothing);
  });

  testWidgets('uma dose: no singular e a barra em vermelho', (tester) async {
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 20, doseGrams: 15),
    );

    expect(find.text('~1 dose de 15 g'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(
      bar.color,
      Theme.of(tester.element(find.byType(Card))).colorScheme.error,
    );
  });

  testWidgets('sem extração: sem a linha das doses', (tester) async {
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 250, doseGrams: null),
    );

    expect(find.textContaining('dose'), findsNothing);
  });

  testWidgets('vazio: sugere arquivar', (tester) async {
    var archived = false;
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 10, doseGrams: 15),
      onArchive: () => archived = true,
    );

    expect(find.text('menos de 1 dose de 15 g'), findsOneWidget);
    await tester.tap(find.text(ptText.actionArchive));
    expect(archived, isTrue);
  });

  testWidgets('vazio, mas já arquivado: sem o botão', (tester) async {
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 0, doseGrams: 15),
    );

    expect(find.text(ptText.bagEmpty), findsNothing);
  });

  testWidgets('em inglês', (tester) async {
    await pumpCard(
      tester,
      const BagLeft(bagGrams: 250, leftGrams: 10, doseGrams: 15),
      onArchive: () {},
      locale: english,
    );

    expect(find.text('~10 g left'), findsOneWidget);
    expect(find.text('of 250 g'), findsOneWidget);
    expect(find.text('less than 1 dose of 15 g'), findsOneWidget);
    expect(find.text(enText.bagEmpty), findsOneWidget);
    expect(enText.bagDoses(3, '15'), '~3 doses of 15 g');
    expect(enText.bagLow(1), 'Running out: ~1 dose');
    expect(enText.beanBagLabel, 'Bag weight');
  });
}
