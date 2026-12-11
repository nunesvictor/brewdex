import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/browser_navigation.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';

/// O navegador avisando uma troca de tela (o gesto de voltar do iPhone, ou
/// o voltar do computador), como o motor do Flutter faz na web.
Future<void> browserGoesTo(WidgetTester tester, String location) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {
          'location': location,
          'state': null,
        }),
      ),
      (_) {},
    );

Future<void> openBean(WidgetTester tester) async {
  await pumpFullApp(
    tester,
    store: storeWith(beansData()),
    overrides: [clockProvider.overrideWithValue(() => today)],
  );
  await tester.tap(find.text('Mantiqueira Catuaí Amarelo'));
  await tester.pumpAndSettle();
  expect(find.byType(BeanDetailPane), findsOneWidget);
}

void main() {
  setUpAll(BrowserNavigation.instance.install);

  testWidgets('voltar pelo navegador: o grão some na hora', (tester) async {
    await openBean(tester);

    await browserGoesTo(tester, Routes.home);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    // Sem a animação do app: no primeiro quadro, o grão já não aparece.
    expect(find.byType(BeanDetailPane), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Sítio Exemplo'), findsOneWidget);
    await tester.pump(BrowserNavigation.window);
  });

  testWidgets('a seta do app continua animada', (tester) async {
    await openBean(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    // No meio da animação, o grão ainda está saindo.
    expect(find.byType(BeanDetailPane), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(BeanDetailPane), findsNothing);
  });

  testWidgets('avançar pelo navegador também entra sem animação', (
    tester,
  ) async {
    await pumpFullApp(
      tester,
      store: storeWith(beansData()),
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    await browserGoesTo(tester, Routes.bean('b1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    // A tela nova já está no lugar, sem deslizar.
    expect(tester.getTopLeft(find.byType(BeanDetailPane)), Offset.zero);
    await tester.pumpAndSettle();
    await tester.pump(BrowserNavigation.window);
  });

  testWidgets('passada a janela, as trocas voltam a ser animadas', (
    tester,
  ) async {
    await openBean(tester);
    await browserGoesTo(tester, Routes.home);
    await tester.pump();
    expect(BrowserNavigation.instance.active, isTrue);

    await tester.pump(BrowserNavigation.window);

    expect(BrowserNavigation.instance.active, isFalse);
    await tester.tap(find.text('Mantiqueira Catuaí Amarelo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getTopLeft(find.byType(BeanDetailPane)).dx, greaterThan(0));
    await tester.pumpAndSettle();
  });

  test('o tema envolve a animação de cada plataforma', () {
    final theme = BrowserAwareTransitionsBuilder.theme();

    expect(
      theme.builders.values,
      everyElement(isA<BrowserAwareTransitionsBuilder>()),
    );
    expect(
      theme.builders.keys,
      containsAll(const PageTransitionsTheme().builders.keys),
    );
  });
}
