import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/helpers.dart';

void main() {
  testWidgets('no celular: a pílula flutuante com Grãos e Ajustes', (
    tester,
  ) async {
    await pumpFullApp(tester);

    expect(find.byType(BarPill), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await tester.tap(find.text(ptText.navSettings));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.text(ptText.navBeans));
    await tester.pumpAndSettle();
    expect(find.byType(BeansPage), findsOneWidget);
  });

  bool expanded(WidgetTester tester) =>
      tester.widget<BarPill>(find.byType(BarPill)).expanded;

  testWidgets('rolar para baixo encolhe a barra; para cima, ela volta', (
    tester,
  ) async {
    await pumpFullApp(tester, location: Routes.settings);
    final list = find.byType(Scrollable).first;

    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(expanded(tester), isFalse);
    // Encolhida, só a aba atual, sem o nome.
    expect(find.text(ptText.navBeans), findsNothing);

    await tester.drag(list, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(expanded(tester), isTrue);
  });

  testWidgets('tocar na pílula encolhida a abre, sem trocar de aba', (
    tester,
  ) async {
    await pumpFullApp(tester, location: Routes.settings);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BarPill));
    await tester.pumpAndSettle();

    expect(expanded(tester), isTrue);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('trocar de tela devolve a barra cheia', (tester) async {
    await pumpFullApp(tester, location: Routes.settings);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(expanded(tester), isFalse);

    appRouter(tester).go(Routes.grinders);
    await tester.pumpAndSettle();

    expect(expanded(tester), isTrue);
  });

  testWidgets('cada aba guarda a sua tela; tocar de novo volta ao começo', (
    tester,
  ) async {
    await pumpFullApp(tester, location: Routes.grinders);
    expect(find.byType(GrindersPane), findsOneWidget);

    await tester.tap(find.text(ptText.navBeans));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.navSettings));
    await tester.pumpAndSettle();
    // Voltou para Moedores, onde a aba estava.
    expect(find.byType(GrindersPane), findsOneWidget);

    await tester.tap(find.text(ptText.navSettings));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(GrindersPane), findsNothing);
  });

  testWidgets('em tela larga: rail com o grão do app no topo', (tester) async {
    await pumpFullApp(tester, size: expandedSize);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BarPill), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is BeanIcon && w.semanticLabel == ptText.appTitle,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text(ptText.navSettings));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });
}
