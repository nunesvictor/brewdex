import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('claro e escuro saem da mesma paleta', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, AppPalette.cafeteria.light.primary);
    expect(dark.colorScheme.primary, AppPalette.cafeteria.dark.primary);
    expect(
      light.extension<AppColors>()?.highlight,
      AppPalette.cafeteria.light.highlight,
    );
    expect(
      dark.extension<AppColors>()?.highlight,
      AppPalette.cafeteria.dark.highlight,
    );
  });

  test('outra paleta muda as cores, sem mexer no tema', () {
    final other = AppPalette(
      id: 'test',
      light: const PaletteColors(
        primary: Color(0xFF2E7D32),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFC8E6C9),
        onPrimaryContainer: Color(0xFF0B2E0F),
        secondaryContainer: Color(0xFFC8E6C9),
        onSecondaryContainer: Color(0xFF0B2E0F),
        surface: Color(0xFFFFFFFF),
        onSurface: Color(0xFF111111),
        onSurfaceVariant: Color(0xFF444444),
        outline: Color(0xFF777777),
        outlineVariant: Color(0xFFDDDDDD),
        surfaceContainerLow: Color(0xFFF5F5F5),
        surfaceContainer: Color(0xFFF0F0F0),
        surfaceContainerHigh: Color(0xFFEAEAEA),
        surfaceContainerHighest: Color(0xFFE0E0E0),
        inverseSurface: Color(0xFF222222),
        onInverseSurface: Color(0xFFF5F5F5),
        inversePrimary: Color(0xFFA5D6A7),
        label: Color(0xFF6A1B9A),
        coffee: Color(0xFF3E2723),
        crema: Color(0xFFBF8040),
        bean: Color(0xFF5D4037),
        highlight: Color(0xFF1565C0),
        highlightContainer: Color(0xFFBBDEFB),
        onHighlightContainer: Color(0xFF0D2A4A),
      ),
      dark: AppPalette.cafeteria.dark,
    );

    expect(AppTheme.light(other).colorScheme.primary, const Color(0xFF2E7D32));
    expect(
      AppTheme.dark(other).colorScheme.primary,
      AppPalette.cafeteria.dark.primary,
    );
  });

  test('cartões sem sombra e campos com cantos arredondados', () {
    final theme = AppTheme.light();

    expect(theme.cardTheme.elevation, 0);
    expect(
      theme.cardTheme.color,
      AppPalette.cafeteria.light.surfaceContainerLow,
    );
    expect(
      (theme.cardTheme.shape! as RoundedRectangleBorder).side.color,
      theme.colorScheme.outlineVariant,
    );
    expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
  });

  test('no iOS, a barra de título fica no fundo e não escurece ao rolar', () {
    final scheme = AppTheme.dark().colorScheme;
    final ios = AppTheme.appBarTheme(scheme, TargetPlatform.iOS)!;

    expect(ios.backgroundColor, scheme.surface);
    expect(ios.surfaceTintColor, Colors.transparent);
    expect(ios.scrolledUnderElevation, 1);
    expect(AppTheme.appBarTheme(scheme, TargetPlatform.android), isNull);
  });

  test('o tema usa a barra do iOS quando a plataforma é iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final theme = AppTheme.light();
    debugDefaultTargetPlatformOverride = null;

    expect(theme.appBarTheme.backgroundColor, theme.colorScheme.surface);
  });

  test('botão flutuante na cor da ação', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(
        theme.floatingActionButtonTheme.backgroundColor,
        theme.colorScheme.primary,
      );
      expect(
        theme.floatingActionButtonTheme.foregroundColor,
        theme.colorScheme.onPrimary,
      );
    }
  });

  test('serifa só nos títulos; o resto na Inter', () {
    final text = AppTheme.light().textTheme;

    expect(text.headlineSmall?.fontFamily, AppFonts.serif);
    expect(text.headlineSmall?.fontSize, 28);
    expect(text.headlineSmall?.fontWeight, FontWeight.w600);
    expect(text.titleLarge?.fontFamily, AppFonts.serif);
    expect(text.titleLarge?.fontSize, 20);
    expect(text.displayLarge?.fontFamily, AppFonts.serif);
    for (final style in [
      text.titleMedium,
      text.titleSmall,
      text.bodyLarge,
      text.bodyMedium,
      text.bodySmall,
      text.labelLarge,
    ]) {
      expect(style?.fontFamily, AppFonts.sans);
    }
  });
}
