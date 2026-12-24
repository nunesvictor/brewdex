import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/widgets/stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('quebra só entre palavras, nunca no meio de uma', () {
    expect(stampLines('rápido'), 'RÁPIDO');
    expect(stampLines('no alvo'), 'NO\nALVO');
    expect(stampLines('fora do estilo'), 'FORA DO\nESTILO');
    expect(stampLines('on target'), 'ON\nTARGET');
  });

  testWidgets('a palavra inteira cabe no círculo, encolhendo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(child: Stamp('extraordinariamente', warning: true)),
        ),
      ),
    );

    final text = find.text('EXTRAORDINARIAMENTE');
    expect(text, findsOneWidget);
    // Uma linha só: a altura é a de uma linha, encolhida.
    expect(tester.widget<Text>(text).softWrap, isFalse);
    expect(tester.getSize(find.byType(Stamp)).width, 70);
    expect(tester.takeException(), isNull);
  });
}
