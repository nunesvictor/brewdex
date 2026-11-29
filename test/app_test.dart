import 'package:brewdex/app.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/helpers.dart';

void main() {
  testWidgets('abre na tela inicial, em português num aparelho em pt', (
    tester,
  ) async {
    await pumpFullApp(tester);

    expect(find.byType(BeansPage), findsOneWidget);
    expect(find.text(ptText.beansEmptyTitle), findsOneWidget);
    // Datas e números seguem o idioma da interface.
    expect(Intl.defaultLocale, 'pt_BR');
  });

  testWidgets('em inglês num aparelho sem português', (tester) async {
    await pumpFullApp(tester, locales: const [Locale('de'), english]);

    expect(find.text(enText.beansEmptyTitle), findsOneWidget);
    expect(Intl.defaultLocale, 'en');
  });

  testWidgets('o Title leva a cor do fundo do tema em uso (theme-color)', (
    tester,
  ) async {
    await pumpFullApp(tester, initialTheme: ThemeMode.dark);

    final title = tester.widget<Title>(
      find.byWidgetPredicate((w) => w is Title && w.title == 'BrewDex').last,
    );
    expect(title.color, AppTheme.dark().colorScheme.surface);
  });

  testWidgets('segue o tema escuro do aparelho', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await pumpFullApp(tester);

    final context = tester.element(find.byType(BeansPage));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  test('o construtor roda de verdade (não só como const)', () {
    // Um `const BrewDexApp()` pode ser resolvido na compilação, e a cobertura
    // às vezes não conta a linha do construtor. Com uma chave criada na hora,
    // ele roda sempre.
    final key = UniqueKey();

    expect(BrewDexApp(key: key).key, key);
  });

  test('o Riverpod não repete o que falhou', () {
    expect(noRetry(0, Exception()), isNull);
  });
}
