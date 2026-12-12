import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/presentation/milks_page.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openMilks(
  WidgetTester tester, {
  LocalStore? store,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store,
  size: size,
  locales: locales,
  location: Routes.milks,
  overrides: [newIdProvider.overrideWithValue(() => 'novo')],
);

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip(ptText.milkActions(name)));
  await tester.pumpAndSettle();
}

Future<void> pickKind(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButtonFormField<MilkKind>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('no celular', () {
    testWidgets('sem leites: o convite cria o primeiro, integral', (
      tester,
    ) async {
      final store = MemoryLocalStore();
      await openMilks(tester, store: store);

      expect(find.text(ptText.milksEmptyTitle), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, ptText.milkNew));
      await tester.pumpAndSettle();
      expect(find.text(ptText.milkKindWhole), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' Italac integral ');
      await save(tester);

      expect(find.text('Italac integral'), findsOneWidget);
      expect(
        find.text('${ptText.milkKindWhole} · ${ptText.grinderShotCount(0)}'),
        findsOneWidget,
      );
      final milk = savedData(store).milks.single;
      expect(milk.id, 'novo');
      expect(milk.kind, MilkKind.whole);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('lista em ordem, com o tipo e as extrações', (tester) async {
      await openMilks(tester, store: storeWith(milkData()));

      expect(find.byType(MilksPane), findsOneWidget);
      expect(find.byType(SettingsPage), findsNothing);
      expect(
        find.text('${ptText.milkKindWhole} · ${ptText.grinderShotCount(2)}'),
        findsOneWidget,
      );
      // Integral e sem lactose (#118).
      expect(
        find.text(
          '${ptText.milkKindWhole} · ${ptText.milkLactoseFreeTag} · '
          '${ptText.grinderShotCount(0)}',
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Italac integral')).dy,
        lessThan(tester.getTopLeft(find.text('Piracanjuba zero lactose')).dy),
      );
    });

    testWidgets('leite sem tipo conhecido mostra só as extrações', (
      tester,
    ) async {
      await openMilks(
        tester,
        store: storeWith(
          BrewData(
            milks: [Milk(id: 'm1', name: 'Aveia', createdAt: fixtureDate)],
          ),
        ),
      );

      expect(find.text(ptText.grinderShotCount(0)), findsOneWidget);
    });

    testWidgets('sem lactose sem tipo (vindo da v0.8.1): "Sem lactose" no '
        'começo', (tester) async {
      await openMilks(
        tester,
        store: storeWith(
          BrewData(
            milks: [
              Milk(
                id: 'm1',
                name: 'Ninho',
                createdAt: fixtureDate,
                lactoseFree: true,
              ),
            ],
          ),
        ),
      );

      expect(
        find.text('Sem lactose · ${ptText.grinderShotCount(0)}'),
        findsOneWidget,
      );
    });

    testWidgets('o interruptor "Sem lactose": liga em qualquer tipo, some no '
        'vegetal (#118)', (tester) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text(ptText.milkLactoseFreeHint), findsOneWidget);
      await tester.tap(find.text(ptText.milkLactoseFreeLabel));
      await tester.pumpAndSettle();
      await pickKind(tester, ptText.milkKindPlant);
      expect(find.text(ptText.milkLactoseFreeLabel), findsNothing);
      await pickKind(tester, ptText.milkKindWhole);
      await tester.enterText(find.byType(TextField), 'Ninho');
      await save(tester);

      final milk = savedData(store).milks.firstWhere((m) => m.id == 'novo');
      expect(milk.kind, MilkKind.whole);
      expect(milk.lactoseFree, isTrue);
    });

    testWidgets('nome vazio ou repetido: erro no campo, sem fechar', (
      tester,
    ) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '  ');
      await save(tester);
      expect(find.text(ptText.grinderNameEmpty), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'i');
      await tester.pump();
      expect(find.text(ptText.grinderNameEmpty), findsNothing);

      await tester.enterText(find.byType(TextField), 'italac integral');
      await save(tester);
      expect(find.text(ptText.milkNameDuplicate), findsOneWidget);
      expect(store.writes, 0);

      // Enter no teclado também salva; o tipo escolhido vai junto.
      await pickKind(tester, ptText.milkKindPlant);
      await tester.enterText(find.byType(TextField), 'Aveia');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Aveia'), findsOneWidget);
      expect(
        savedData(store).milks.firstWhere((m) => m.id == 'novo').kind,
        MilkKind.plant,
      );
    });

    testWidgets('cancelar não cria nada', (tester) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Aveia');
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();

      expect(find.text('Aveia'), findsNothing);
      expect(store.writes, 0);
    });

    testWidgets('edita nome e tipo pelo menu, com o atual preenchido', (
      tester,
    ) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await openMenu(tester, 'Piracanjuba zero lactose');
      await tester.tap(find.text(ptText.actionEdit));
      await tester.pumpAndSettle();

      expect(find.text(ptText.milkEditTitle), findsOneWidget);
      expect(
        find.widgetWithText(TextField, 'Piracanjuba zero lactose'),
        findsOneWidget,
      );
      await pickKind(tester, ptText.milkKindSkimmed);
      await tester.enterText(find.byType(TextField), 'Piracanjuba desnatado');
      await save(tester);

      final milk = savedData(store).milks.firstWhere((m) => m.id == 'm2');
      expect(milk.name, 'Piracanjuba desnatado');
      expect(milk.kind, MilkKind.skimmed);
      expect(milk.lactoseFree, isTrue);
    });

    testWidgets('editar e cancelar não muda nada', (tester) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await openMenu(tester, 'Italac integral');
      await tester.tap(find.text(ptText.actionEdit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();

      expect(store.writes, 0);
    });

    testWidgets('apagar o leite sem extrações: confirma, sem aviso', (
      tester,
    ) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await openMenu(tester, 'Piracanjuba zero lactose');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(
        find.text(ptText.milkDeleteTitle('Piracanjuba zero lactose')),
        findsOneWidget,
      );
      expect(find.text(ptText.milkDeleteInUse(0)), findsNothing);
      await tester.tap(find.text(ptText.actionCancel));
      await tester.pumpAndSettle();
      expect(store.writes, 0);

      await openMenu(tester, 'Piracanjuba zero lactose');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(find.text('Piracanjuba zero lactose'), findsNothing);
      expect(savedData(store).milks.map((m) => m.id), ['m1']);
    });

    testWidgets('leite em uso: avisa e apaga; as extrações ficam', (
      tester,
    ) async {
      final store = storeWith(milkData());
      await openMilks(tester, store: store);
      await openMenu(tester, 'Italac integral');
      await tester.tap(find.text(ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(find.text(ptText.milkDeleteInUse(2)), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, ptText.actionDelete));
      await tester.pumpAndSettle();

      expect(savedData(store).milks.map((m) => m.id), ['m2']);
      expect(savedData(store).shots, hasLength(2));
    });

    testWidgets('gravação que falha: avisa e o leite não aparece', (
      tester,
    ) async {
      await openMilks(
        tester,
        store: FailingLocalStore(storeWith(milkData()).raw),
      );
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Aveia');
      await save(tester);

      expect(find.text(ptText.saveError), findsOneWidget);
      expect(find.text('Aveia'), findsNothing);
    });

    testWidgets('em inglês', (tester) async {
      await openMilks(
        tester,
        store: storeWith(milkData(shots: 1)),
        locales: const [english],
      );

      expect(find.text(enText.milksTitle), findsOneWidget);
      expect(find.text('Whole · 1 shot'), findsOneWidget);
      expect(find.text(enText.milkNew), findsOneWidget);
    });
  });

  testWidgets('em tela larga, a rota dos leites abre Ajustes ao lado', (
    tester,
  ) async {
    await openMilks(
      tester,
      store: storeWith(const BrewData()),
      size: expandedSize,
    );

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(MilksPane), findsOneWidget);
    expect(find.text(ptText.milksEmptyTitle), findsOneWidget);
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, ptText.milksTitle),
    );
    expect(tile.selected, isTrue);
  });
}
