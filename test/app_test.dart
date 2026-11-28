import 'package:brewdex/app.dart';
import 'package:brewdex/features/home/presentation/home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/helpers.dart';

void main() {
  testWidgets('abre na tela inicial, em português num aparelho em pt', (
    tester,
  ) async {
    await pumpFullApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(ptText.homeMessage), findsOneWidget);
    // Datas e números seguem o idioma da interface.
    expect(Intl.defaultLocale, 'pt_BR');
  });

  testWidgets('em inglês num aparelho sem português', (tester) async {
    await pumpFullApp(tester, locales: const [Locale('de'), english]);

    expect(find.text(enText.homeMessage), findsOneWidget);
    expect(Intl.defaultLocale, 'en');
  });

  testWidgets('segue o tema escuro do aparelho', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await pumpFullApp(tester);

    final context = tester.element(find.byType(HomePage));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  test('o Riverpod não repete o que falhou', () {
    expect(noRetry(0, Exception()), isNull);
  });
}
