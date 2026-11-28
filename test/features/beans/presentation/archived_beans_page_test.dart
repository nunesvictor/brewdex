import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openArchived(
  WidgetTester tester, {
  LocalStore? store,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(beansData()),
  size: size,
  locales: locales,
  location: Routes.archivedBeans,
);

void main() {
  testWidgets(
    'lista os arquivados com as extrações; desarquivar devolve à lista',
    (tester) async {
      final store = storeWith(beansData());
      await openArchived(tester, store: store);

      expect(find.text(ptText.beansArchivedHint), findsOneWidget);
      expect(find.text('Bourbon Amarelo'), findsOneWidget);
      expect(
        find.text('Torrefação Exemplo · Natural · 1 extração'),
        findsOneWidget,
      );

      await tester.tap(find.text(ptText.actionUnarchive));
      await tester.pumpAndSettle();
      expect(find.text('Bourbon Amarelo'), findsNothing);
      expect(find.text(ptText.beansArchivedEmpty), findsOneWidget);
      expect(
        savedData(store).beans.firstWhere((b) => b.id == 'b4').archived,
        isFalse,
      );

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Bourbon Amarelo'), findsOneWidget);
    },
  );

  testWidgets('em tela larga e em inglês', (tester) async {
    await openArchived(
      tester,
      size: expandedSize,
      locales: const [english],
      store: MemoryLocalStore(),
    );

    expect(find.text(enText.beansArchivedTitle), findsOneWidget);
    expect(find.text(enText.beansArchivedEmpty), findsOneWidget);
  });
}
