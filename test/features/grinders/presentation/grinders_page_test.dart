import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/grinders/presentation/grinder_name_dialog.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openGrinders(
  WidgetTester tester, {
  LocalStore? store,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store,
  size: size,
  locales: locales,
  location: Routes.grinders,
  overrides: [newIdProvider.overrideWithValue(() => 'novo')],
);

Future<void> typeName(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField), name);
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip(ptText.grinderActions(name)));
  await tester.pumpAndSettle();
}

void main() {
  group('no celular', () {
    testWidgets('sem moedores: o convite cria o primeiro', (tester) async {
      final store = MemoryLocalStore();
      await openGrinders(tester, store: store);

      expect(find.text(ptText.grindersEmptyTitle), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, ptText.grinderNew));
      await tester.pumpAndSettle();
      await typeName(tester, ' Kingrinder K6 ');

      expect(find.text('Kingrinder K6'), findsOneWidget);
      expect(find.text(ptText.grinderShotCount(0)), findsOneWidget);
      expect(savedData(store).grinders.single.id, 'novo');
      // Com um moedor, o botão flutuante aparece.
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('lista em ordem, com as extrações de cada um', (tester) async {
      await openGrinders(tester, store: storeWith(grinderData()));

      expect(find.byType(GrindersPane), findsOneWidget);
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.text(ptText.grinderShotCount(12)), findsOneWidget);
      expect(find.text(ptText.grinderShotCount(0)), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Kingrinder K6')).dy,
        lessThan(tester.getTopLeft(find.text('Moedor do trabalho')).dy),
      );
    });

    testWidgets('nome vazio ou repetido: erro no campo, sem fechar', (
      tester,
    ) async {
      final store = storeWith(grinderData());
      await openGrinders(tester, store: store);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await typeName(tester, '  ');
      expect(find.text(ptText.grinderNameEmpty), findsOneWidget);
      // Digitar de novo tira o erro.
      await tester.enterText(find.byType(TextField), 'k');
      await tester.pump();
      expect(find.text(ptText.grinderNameEmpty), findsNothing);

      await typeName(tester, 'kingrinder k6');
      expect(find.text(ptText.grinderNameDuplicate), findsOneWidget);
      expect(find.byType(GrinderNameDialog), findsOneWidget);
      expect(store.writes, 0);

      // Enter no teclado também salva.
      await tester.enterText(find.byType(TextField), 'Comandante');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Comandante'), findsOneWidget);
    });

    testWidgets('cancelar não cria nada', (tester) async {
      final store = storeWith(grinderData());
      await openGrinders(tester, store: store);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Comandante');
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();

      expect(find.text('Comandante'), findsNothing);
      expect(store.writes, 0);
    });

    testWidgets('renomeia pelo menu, com o nome atual preenchido', (
      tester,
    ) async {
      final store = storeWith(grinderData());
      await openGrinders(tester, store: store);
      await openMenu(tester, 'Moedor do trabalho');
      await tester.tap(find.text(ptText.actionRename));
      await tester.pumpAndSettle();

      expect(
        find.text(ptText.grinderRenameTitle.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextField, 'Moedor do trabalho'),
        findsOneWidget,
      );
      await typeName(tester, 'Kingrinder K6');
      expect(find.text(ptText.grinderNameDuplicate), findsOneWidget);
      await typeName(tester, 'Moedor de casa');

      expect(find.text('Moedor de casa'), findsOneWidget);
      expect(
        savedData(store).grinders.map((g) => g.name),
        contains('Moedor de casa'),
      );
    });

    testWidgets('apaga o moedor sem extrações, depois de confirmar', (
      tester,
    ) async {
      final store = storeWith(grinderData());
      await openGrinders(tester, store: store);

      await openMenu(tester, 'Moedor do trabalho');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();
      expect(
        find.text(ptText.grinderDeleteTitle('Moedor do trabalho')),
        findsOneWidget,
      );
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();
      expect(find.text('Moedor do trabalho'), findsOneWidget);

      await openMenu(tester, 'Moedor do trabalho');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(find.text('Moedor do trabalho'), findsNothing);
      expect(savedData(store).grinders.map((g) => g.id), ['g1']);
    });

    testWidgets('moedor em uso: explica e não apaga', (tester) async {
      final store = storeWith(grinderData());
      await openGrinders(tester, store: store);
      await openMenu(tester, 'Kingrinder K6');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(
        find.text(ptText.grinderInUseTitle('Kingrinder K6')),
        findsOneWidget,
      );
      expect(find.text(ptText.grinderInUseBody(12)), findsOneWidget);
      await tester.tap(find.text(ptText.actionOk));
      await tester.pumpAndSettle();
      expect(find.text('Kingrinder K6'), findsOneWidget);
      expect(store.writes, 0);
    });

    testWidgets('gravação que falha: avisa e o moedor some de novo', (
      tester,
    ) async {
      final data = grinderData();
      await openGrinders(tester, store: FailingLocalStore(storeWith(data).raw));
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await typeName(tester, 'Comandante');

      expect(find.text(ptText.saveError), findsOneWidget);
      expect(find.text('Comandante'), findsNothing);
    });

    testWidgets('dados ilegíveis: explica, sem botão de novo moedor', (
      tester,
    ) async {
      await openGrinders(tester, store: MemoryLocalStore('{x'));

      expect(find.text(ptText.dataLoadError), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('em inglês', (tester) async {
      await openGrinders(
        tester,
        store: storeWith(grinderData(shots: 1)),
        locales: const [english],
      );

      expect(find.text(enText.grindersTitle), findsOneWidget);
      expect(find.text('1 shot'), findsOneWidget);
      expect(find.text(enText.grinderNew), findsOneWidget);
    });
  });

  testWidgets('em tela larga, a rota dos moedores abre Ajustes ao lado', (
    tester,
  ) async {
    await openGrinders(
      tester,
      store: storeWith(const BrewData()),
      size: expandedSize,
    );

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(GrindersPane), findsOneWidget);
    expect(find.text(ptText.grindersEmptyTitle), findsOneWidget);
  });
}
