import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  testWidgets('no celular: moedores, tema e versão; Moedores abre a lista', (
    tester,
  ) async {
    await pumpFullApp(
      tester,
      store: storeWith(grinderData()),
      location: Routes.settings,
    );

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(GrindersPane), findsNothing);
    expect(find.text(ptText.grinderCount(2)), findsOneWidget);
    expect(find.text(ptText.themeSystemHint), findsOneWidget);
    expect(find.text(ptText.appVersion('dev')), findsOneWidget);

    await tester.tap(find.text(ptText.grindersTitle));
    await tester.pumpAndSettle();
    expect(find.byType(GrindersPane), findsOneWidget);
    expect(find.text('Kingrinder K6'), findsOneWidget);

    // Voltar leva de novo a Ajustes.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('troca o tema na hora e guarda a escolha', (tester) async {
    final storage = MemoryThemeModeStorage();
    await pumpFullApp(tester, themeStorage: storage, location: Routes.settings);

    await tester.tap(find.text(ptText.themeDark));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(SettingsPage));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(storage.mode, ThemeMode.dark);
  });

  testWidgets('abre no tema guardado', (tester) async {
    await pumpFullApp(
      tester,
      initialTheme: ThemeMode.dark,
      location: Routes.settings,
    );

    final context = tester.element(find.byType(SettingsPage));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('em tela larga, a lista de moedores fica ao lado', (
    tester,
  ) async {
    await pumpFullApp(
      tester,
      size: expandedSize,
      store: storeWith(grinderData()),
      location: Routes.settings,
    );

    expect(find.byType(GrindersPane), findsOneWidget);
    expect(find.text('Kingrinder K6'), findsOneWidget);
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, ptText.grindersTitle),
    );
    expect(tile.selected, isTrue);
    expect(tile.trailing, isNull);
  });

  testWidgets('em inglês', (tester) async {
    await pumpFullApp(
      tester,
      locales: const [english],
      location: Routes.settings,
    );

    expect(find.text(enText.settingsEquipment), findsOneWidget);
    expect(find.text(enText.grinderCount(0)), findsOneWidget);
    expect(find.text(enText.themeSystem), findsOneWidget);
  });
}
