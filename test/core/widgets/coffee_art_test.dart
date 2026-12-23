import 'dart:ui';

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {ThemeData? theme}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: Scaffold(body: Center(child: child)),
        ),
      );

  const colors = ArtColors(
    ink: Color(0xFF000000),
    cup: Color(0xFFFFFFFF),
    coffee: Color(0xFF4A2A17),
    crema: Color(0xFFC08043),
    bean: Color(0xFF6B3E22),
  );

  group('CoffeeArtView', () {
    testWidgets('tamanho 5:4 e as cores do tema', (tester) async {
      await pump(tester, const CoffeeArtView(CoffeeArt.espresso, width: 100));

      expect(tester.getSize(find.byType(CoffeeArtView)), const Size(100, 80));
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(CoffeeArtView),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as CoffeeArtPainter;
      final palette = AppPalette.cafeteria.light;
      expect(painter.colors.ink, palette.onSurface);
      expect(painter.colors.cup, palette.surfaceContainerLow);
      expect(painter.colors.crema, palette.crema);
    });

    testWidgets('com rótulo, o leitor de tela diz o que é', (tester) async {
      await pump(
        tester,
        const CoffeeArtView(
          CoffeeArt.pourOver,
          width: 40,
          semanticLabel: 'Coado',
        ),
      );

      expect(find.bySemanticsLabel('Coado'), findsOneWidget);
    });

    test('desenha cada ilustração', () {
      for (final art in CoffeeArt.values) {
        final recorder = PictureRecorder();
        CoffeeArtPainter(
          art,
          colors,
        ).paint(Canvas(recorder), const Size(150, 120));
        expect(recorder.endRecording(), isNotNull);
      }
    });

    test('só repinta quando muda o desenho ou as cores', () {
      const a = CoffeeArtPainter(CoffeeArt.espresso, colors);

      expect(
        a.shouldRepaint(const CoffeeArtPainter(CoffeeArt.espresso, colors)),
        isFalse,
      );
      expect(
        a.shouldRepaint(const CoffeeArtPainter(CoffeeArt.pourOver, colors)),
        isTrue,
      );
    });
  });

  group('ArtColors', () {
    test('igualdade por valor; o sulco é o grão mais escuro', () {
      const same = ArtColors(
        ink: Color(0xFF000000),
        cup: Color(0xFFFFFFFF),
        coffee: Color(0xFF4A2A17),
        crema: Color(0xFFC08043),
        bean: Color(0xFF6B3E22),
      );

      expect(colors, same);
      expect(colors.hashCode, same.hashCode);
      expect(colors == Object(), isFalse);
      expect(
        colors.beanLine.computeLuminance(),
        lessThan(colors.bean.computeLuminance()),
      );
    });
  });

  group('CoffeeBeans', () {
    testWidgets('um grão é quadrado; três ficam lado a lado', (tester) async {
      await pump(tester, const CoffeeBeans(count: 1));
      expect(tester.getSize(find.byType(CoffeeBeans)), const Size(24, 24));

      await pump(tester, const CoffeeBeans(size: 40));
      expect(tester.getSize(find.byType(CoffeeBeans)), const Size(70, 40));
    });

    testWidgets('no escuro, o grão da paleta escura', (tester) async {
      await pump(tester, const CoffeeBeans(), theme: AppTheme.dark());

      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(CoffeeBeans),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as CoffeeBeansPainter;
      expect(painter.colors.bean, AppPalette.cafeteria.dark.bean);
    });

    test('desenha um, dois ou três grãos', () {
      for (final count in [1, 2, 3]) {
        final recorder = PictureRecorder();
        CoffeeBeansPainter(
          count,
          colors,
        ).paint(Canvas(recorder), const Size(70, 40));
        expect(recorder.endRecording(), isNotNull);
      }
    });

    test('só repinta quando muda', () {
      const a = CoffeeBeansPainter(3, colors);

      expect(a.shouldRepaint(const CoffeeBeansPainter(3, colors)), isFalse);
      expect(a.shouldRepaint(const CoffeeBeansPainter(1, colors)), isTrue);
    });
  });
}
