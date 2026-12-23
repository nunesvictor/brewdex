import 'dart:ui';

import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/theme/paper_texture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<PaperDotsPainter> pump(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const PaperTexture(child: Text('tela')),
      ),
    );
    // A troca de tema no MaterialApp é animada.
    await tester.pumpAndSettle();
    return tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<PaperDotsPainter>()
        .single;
  }

  testWidgets('a tela embaixo e os pontos por cima, sem pegar toques', (
    tester,
  ) async {
    await pump(tester, AppTheme.light());

    expect(find.text('tela'), findsOneWidget);
    final dots = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is PaperDotsPainter,
    );
    expect(
      find.ancestor(of: dots, matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
  });

  testWidgets('pontos bem leves, no claro e no escuro', (tester) async {
    final light = await pump(tester, AppTheme.light());
    final dark = await pump(tester, AppTheme.dark());

    expect(light.color.a, lessThan(0.1));
    expect(dark.color.a, lessThan(0.1));
    expect(light.color, isNot(dark.color));
  });

  test('só repinta quando a cor muda', () {
    const a = PaperDotsPainter(Color(0x10000000));

    expect(a.shouldRepaint(const PaperDotsPainter(Color(0x10000000))), isFalse);
    expect(a.shouldRepaint(const PaperDotsPainter(Color(0x10FFFFFF))), isTrue);
  });

  test('desenha os pontos', () {
    final recorder = PictureRecorder();
    const PaperDotsPainter(Color(0x10000000))
        .paint(Canvas(recorder), const Size(30, 30));

    expect(recorder.endRecording(), isNotNull);
  });
}
