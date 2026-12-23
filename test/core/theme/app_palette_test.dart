import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/contrast.dart';

void main() {
  for (final brightness in Brightness.values) {
    final colors = AppPalette.cafeteria.of(brightness);
    final scheme = colors.scheme(brightness);

    group('A · Creme, ${brightness.name}', () {
      test('o esquema usa as cores exatas do mock', () {
        expect(scheme.brightness, brightness);
        expect(scheme.primary, colors.primary);
        expect(scheme.surface, colors.surface);
        expect(scheme.surfaceContainerLow, colors.surfaceContainerLow);
        expect(scheme.onSurfaceVariant, colors.onSurfaceVariant);
        expect(scheme.inversePrimary, colors.inversePrimary);
        // Sem tinta marrom nas superfícies elevadas.
        expect(scheme.surfaceTint, colors.onSurface);
      });

      test('textos legíveis (4,5:1)', () {
        final pairs = {
          'texto no fundo': (colors.onSurface, colors.surface),
          'texto secundário no fundo': (
            colors.onSurfaceVariant,
            colors.surface,
          ),
          'texto secundário no cartão': (
            colors.onSurfaceVariant,
            colors.surfaceContainerLow,
          ),
          'botão': (colors.onPrimary, colors.primary),
          'ação no fundo': (colors.primary, colors.surface),
          'ação no cartão': (colors.primary, colors.surfaceContainerLow),
          'botão flutuante': (
            colors.onPrimaryContainer,
            colors.primaryContainer,
          ),
          'navegação': (colors.onSecondaryContainer, colors.secondaryContainer),
          'selo de referência': (
            colors.onHighlightContainer,
            colors.highlightContainer,
          ),
          'aviso': (colors.onInverseSurface, colors.inverseSurface),
        };
        for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
        }
      });

      test('destaque e contornos visíveis (3:1)', () {
        expect(contrast(colors.highlight, colors.surface), greaterThan(3));
        expect(
          contrast(colors.highlight, colors.surfaceContainerLow),
          greaterThan(3),
        );
        expect(contrast(colors.outline, colors.surface), greaterThan(3));
      });

      test('rótulos (carimbos) visíveis (3:1)', () {
        expect(contrast(colors.label, colors.surface), greaterThan(3));
        expect(
          contrast(colors.label, colors.surfaceContainerLow),
          greaterThan(3),
        );
      });
    });
  }

  group('AppColors', () {
    final light = AppPalette.cafeteria.light.extension;
    final dark = AppPalette.cafeteria.dark.extension;

    test('copyWith troca só o que foi pedido', () {
      final copy = light.copyWith(highlight: Colors.red);

      expect(copy.highlight, Colors.red);
      expect(copy.label, light.label);
      expect(light.copyWith(label: Colors.blue).label, Colors.blue);
      expect(light.copyWith(coffee: Colors.blue).coffee, Colors.blue);
      expect(light.copyWith(crema: Colors.blue).crema, Colors.blue);
      expect(light.copyWith(bean: Colors.blue).bean, Colors.blue);
      expect(copy.coffee, light.coffee);
      expect(copy.highlightContainer, light.highlightContainer);
      expect(copy.onHighlightContainer, light.onHighlightContainer);
      expect(light.copyWith().highlight, light.highlight);
    });

    test('lerp vai de um tema ao outro', () {
      expect(light.lerp(dark, 0).highlight, light.highlight);
      expect(light.lerp(dark, 1).label, dark.label);
      expect(light.lerp(dark, 1).coffee, dark.coffee);
      expect(light.lerp(dark, 1).crema, dark.crema);
      expect(light.lerp(dark, 1).bean, dark.bean);
      expect(light.lerp(dark, 1).highlightContainer, dark.highlightContainer);
      expect(
        light.lerp(dark, 1).onHighlightContainer,
        dark.onHighlightContainer,
      );
      expect(light.lerp(null, 0.5), same(light));
    });

    testWidgets('of lê do tema, ou cai na paleta padrão', (tester) async {
      late AppColors fromTheme;
      late AppColors fallback;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) {
              fromTheme = AppColors.of(context);
              return Theme(
                data: ThemeData(),
                child: Builder(
                  builder: (context) {
                    fallback = AppColors.of(context);
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(fromTheme.highlight, dark.highlight);
      expect(fallback.highlight, light.highlight);
    });
  });
}
