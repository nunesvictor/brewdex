import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('claro e escuro saem da mesma paleta', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme, AppPalette.coffee.scheme(Brightness.light));
    expect(dark.colorScheme, AppPalette.coffee.scheme(Brightness.dark));
  });

  test('outra paleta muda as cores, sem mexer no tema', () {
    const other = AppPalette(id: 'test', seed: Color(0xFF2E7D32));

    expect(
      AppTheme.light(other).colorScheme.primary,
      isNot(AppTheme.light().colorScheme.primary),
    );
  });

  test('cartões sem sombra e campos com cantos arredondados', () {
    final theme = AppTheme.light();

    expect(theme.cardTheme.elevation, 0);
    expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
  });
}
