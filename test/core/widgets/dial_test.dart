import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/widgets/dial.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('o mostrador não gira: tocar abre o ajuste (v1.0.1)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Dial(
              label: 'Moagem',
              value: '12',
              error: true,
              changed: true,
              footer: 'era 11',
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );

    final node = tester.getSemantics(find.byType(Dial));
    expect(node.label, 'Moagem');
    expect(node.value, '12');
    expect(node.flagsCollection.isSlider, isFalse);
    // Arrastar em volta não faz nada; tocar abre.
    await tester.drag(find.byType(CustomPaint).last, const Offset(40, 40));
    expect(taps, 0);
    await tester.tap(find.text('12'));
    expect(taps, 1);
    expect(find.text('MOAGEM'), findsOneWidget);
    handle.dispose();
  });

  test('o desenho só repinta quando muda', () {
    const painter = DialPainter(
      turns: .1,
      face: Colors.white,
      rim: Colors.black,
      rimWidth: 1.5,
      ticks: Colors.grey,
      pointer: Colors.black,
    );
    expect(painter.shouldRepaint(painter), isFalse);
    expect(
      painter.shouldRepaint(
        const DialPainter(
          turns: .2,
          face: Colors.white,
          rim: Colors.black,
          rimWidth: 1.5,
          ticks: Colors.grey,
          pointer: Colors.black,
        ),
      ),
      isTrue,
    );
  });
}
