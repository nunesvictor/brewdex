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
    expect(light.colorScheme.primary, AppPalette.creme.light.primary);
    expect(dark.colorScheme.primary, AppPalette.creme.dark.primary);
    expect(
      light.extension<AppColors>()?.highlight,
      AppPalette.creme.light.highlight,
    );
    expect(
      dark.extension<AppColors>()?.highlight,
      AppPalette.creme.dark.highlight,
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
        highlight: Color(0xFF1565C0),
        highlightContainer: Color(0xFFBBDEFB),
        onHighlightContainer: Color(0xFF0D2A4A),
      ),
      dark: AppPalette.creme.dark,
    );

    expect(AppTheme.light(other).colorScheme.primary, const Color(0xFF2E7D32));
    expect(
      AppTheme.dark(other).colorScheme.primary,
      AppPalette.creme.dark.primary,
    );
  });

  test('cartões sem sombra e campos com cantos arredondados', () {
    final theme = AppTheme.light();

    expect(theme.cardTheme.elevation, 0);
    expect(theme.cardTheme.color, AppPalette.creme.light.surfaceContainerLow);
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
}
