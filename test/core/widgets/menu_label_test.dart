import 'dart:ui';

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    ),
  );

  testWidgets('rótulo em caixa alta, na cor de carimbo', (tester) async {
    await pump(tester, const MenuLabel('Orfeu'));

    final text = tester.widget<Text>(find.text('ORFEU'));
    expect(text.style?.color, AppPalette.cafeteria.light.label);
    expect(text.style?.letterSpacing, greaterThan(1));
  });

  testWidgets('régua pontilhada de ponta a ponta', (tester) async {
    await pump(tester, const Column(children: [DottedRule()]));

    expect(tester.getSize(find.byType(DottedRule)).width, 800);
  });

  test('a régua desenha os traços e só repinta quando a cor muda', () {
    const a = DottedRulePainter(Color(0xFF000000));
    final recorder = PictureRecorder();
    a.paint(Canvas(recorder), const Size(40, 13));

    expect(recorder.endRecording(), isNotNull);
    expect(
      a.shouldRepaint(const DottedRulePainter(Color(0xFF000000))),
      isFalse,
    );
    expect(a.shouldRepaint(const DottedRulePainter(Color(0xFFFFFFFF))), isTrue);
  });
}
