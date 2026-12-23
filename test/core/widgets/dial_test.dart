import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/widgets/dial.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<int>> pump(WidgetTester tester, {bool error = false}) async {
    final steps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Dial(
              label: 'Moagem',
              value: '12',
              error: error,
              increasedValue: '13',
              decreasedValue: '11',
              onStep: steps.add,
            ),
          ),
        ),
      ),
    );
    return steps;
  }

  testWidgets('girar em círculo anda um passo a cada 15°', (tester) async {
    final steps = await pump(tester);
    final center = tester.getCenter(find.byType(CustomPaint).last);

    // Um quarto de volta no sentido do relógio, saindo de cima: 6 passos
    // (ou 5: o começo do arraste fica com o gesto, até ele virar arraste).
    final gesture = await tester.startGesture(center + const Offset(0, -40));
    for (var i = 1; i <= 9; i++) {
      final angle = -1.5708 + i * 0.1745;
      await gesture.moveTo(center + Offset.fromDirection(angle, 40));
    }
    await gesture.up();
    expect(steps, everyElement(1));
    expect(steps.length, inInclusiveRange(5, 6));

    // De volta, passando pelo lado esquerdo (de −π para π): para trás.
    steps.clear();
    final back = await tester.startGesture(
      center + Offset.fromDirection(-2.9, 40),
    );
    await back.moveTo(center + Offset.fromDirection(-3.1, 40));
    await back.moveTo(center + Offset.fromDirection(3.1, 40));
    await back.moveTo(center + Offset.fromDirection(2.6, 40));
    await back.up();
    expect(steps, everyElement(-1));
    expect(steps, isNotEmpty);
  });

  testWidgets('no leitor de tela: aumentar e diminuir andam um passo', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final steps = await pump(tester, error: true);

    final node = tester.getSemantics(find.byType(Dial));
    expect(node.label, 'Moagem');
    expect(node.value, '12');
    expect(node.increasedValue, '13');
    final slider = find.semantics.byLabel('Moagem');
    tester.semantics
      ..increase(slider)
      ..decrease(slider);
    expect(steps, [1, -1]);
    handle.dispose();
  });
}
