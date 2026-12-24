import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('segue o IconTheme, como um Icon', (tester) async {
    await tester.pumpWidget(
      const IconTheme(
        data: IconThemeData(size: 40, color: Color(0xFF6F4E37)),
        child: Center(child: BeanIcon()),
      ),
    );

    expect(tester.getSize(find.byType(BeanIcon)), const Size.square(40));
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(BeanIcon),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((paint.painter! as BeanPainter).color, const Color(0xFF6F4E37));
  });

  testWidgets('tamanho e cor próprios; rótulo de acessibilidade', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: BeanIcon(size: 20, color: Colors.red, semanticLabel: 'Grão'),
        ),
      ),
    );

    expect(tester.getSize(find.byType(BeanIcon)), const Size.square(20));
    expect(find.bySemanticsLabel('Grão'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('sem IconTheme: 24 px e preto', (tester) async {
    await tester.pumpWidget(const Center(child: BeanIcon()));

    expect(tester.getSize(find.byType(BeanIcon)), const Size.square(24));
  });

  testWidgets('cheio: o grão pintado, com o sulco vazado (#170)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Center(
        child: RepaintBoundary(
          child: BeanIcon(size: 48, filled: true, color: Colors.black),
        ),
      ),
    );

    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(BeanIcon),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((paint.painter! as BeanPainter).filled, isTrue);
    // O desenho passa sem erro pela camada do recorte.
    expect(tester.takeException(), isNull);
  });

  test('só redesenha quando a cor ou o preenchimento mudam', () {
    const brown = BeanPainter(Color(0xFF6F4E37));

    expect(brown.shouldRepaint(const BeanPainter(Color(0xFF6F4E37))), isFalse);
    expect(brown.shouldRepaint(const BeanPainter(Colors.white)), isTrue);
    expect(
      brown.shouldRepaint(const BeanPainter(Color(0xFF6F4E37), filled: true)),
      isTrue,
    );
  });
}
