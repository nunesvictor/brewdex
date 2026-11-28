import 'package:brewdex/features/home/presentation/home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/helpers.dart';

void main() {
  testWidgets('no celular: título, ícone e a mensagem', (tester) async {
    await pumpWidgetApp(tester, const HomePage());

    expect(find.text(ptText.appTitle), findsOneWidget);
    expect(find.text(ptText.homeMessage), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.coffee)).size, 64);
  });

  testWidgets('em tela larga, o ícone cresce', (tester) async {
    await pumpWidgetApp(tester, const HomePage(), size: expandedSize);

    expect(tester.widget<Icon>(find.byIcon(Icons.coffee)).size, 96);
  });

  testWidgets('em inglês', (tester) async {
    await pumpWidgetApp(tester, const HomePage(), locale: english);

    expect(find.text(enText.homeMessage), findsOneWidget);
  });
}
