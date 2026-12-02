import 'package:brewdex/core/router/browser_navigation.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:flutter/foundation.dart';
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
      appBarTheme: appBarTheme(scheme, defaultTargetPlatform),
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
      // As animações de troca de tela da plataforma, menos as que vêm do
      // navegador (o gesto de voltar do iPhone, #59).
      pageTransitionsTheme: BrowserAwareTransitionsBuilder.theme(),
    );
  }

  /// A barra de título no iOS (também no navegador do iPhone; #21, como o
  /// frontend#205 do iShinyDex). Ela não muda de cor quando a lista rola
  /// por baixo: fica igual à faixa da hora, que no iPhone não é desenhada
  /// pelo app. Ganha só uma sombra de 1 px, a linha fina do iOS. Nas outras
  /// plataformas, fica o padrão do Material 3 (a barra muda de tom).
  @visibleForTesting
  static AppBarThemeData? appBarTheme(
    ColorScheme scheme,
    TargetPlatform platform,
  ) => platform == TargetPlatform.iOS
      ? AppBarThemeData(
          // Com a cor definida, o Material 3 não troca pela
          // `surfaceContainer` ao rolar.
          backgroundColor: scheme.surface,
          // Sem isto, com elevação o Material 3 pinta a barra com o
          // `surfaceTint` e ela escurece do mesmo jeito (o degradê do #21).
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 1,
          shadowColor: scheme.outlineVariant,
        )
      : null;
}
