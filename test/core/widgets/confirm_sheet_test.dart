import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/confirm_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/helpers.dart';

void main() {
  testWidgets('o botão de alerta confirma; em inglês', (tester) async {
    bool? result;
    await pumpWidgetApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await confirmSheet(
            context,
            title: 'Delete it?',
            body: 'It cannot be undone.',
            action: 'Delete',
          ),
          child: const Text('open'),
        ),
      ),
      locale: english,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('It cannot be undone.'), findsOneWidget);
    expect(find.text(enText.actionCancel), findsOneWidget);
    expect(tester.widget<BigButton>(find.byType(BigButton)).danger, isTrue);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('fechar por fora não confirma; o aviso é opcional', (
    tester,
  ) async {
    bool? result;
    await pumpWidgetApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await confirmSheet(
            context,
            title: 'Delete it?',
            action: 'Delete',
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Delete it?'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
