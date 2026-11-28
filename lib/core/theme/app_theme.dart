import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Tema Material 3 do app, montado a partir de uma [AppPalette].
abstract final class AppTheme {
  static ThemeData light([AppPalette palette = AppPalette.coffee]) =>
      _build(palette, Brightness.light);

  static ThemeData dark([AppPalette palette = AppPalette.coffee]) =>
      _build(palette, Brightness.dark);

  static ThemeData _build(AppPalette palette, Brightness brightness) {
    final scheme = palette.scheme(brightness);
    return ThemeData(
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      // Padrão dos campos de formulário: contorno com cantos de 12.
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      // Avisos flutuantes, acima da barra de navegação.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
