import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Tema Material 3 do app, montado a partir de uma [AppPalette] (por
/// padrão, a A · Creme).
abstract final class AppTheme {
  static ThemeData light([AppPalette palette = AppPalette.creme]) =>
      _build(palette.light, Brightness.light);

  static ThemeData dark([AppPalette palette = AppPalette.creme]) =>
      _build(palette.dark, Brightness.dark);

  static ThemeData _build(PaletteColors colors, Brightness brightness) {
    final scheme = colors.scheme(brightness);
    return ThemeData(
      colorScheme: scheme,
      extensions: [colors.extension],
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
