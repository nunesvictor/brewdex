import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// As duas fontes do tema da cafeteria (#140). Vão junto com o app
/// (`assets/fonts/`), para funcionar sem internet: cortadas do Google
/// Fonts nos pesos usados e só com o alfabeto latino.
abstract final class AppFonts {
  /// Sem serifa, para quase tudo: rótulos, textos, campos e botões.
  static const sans = 'Inter';

  /// Com serifa, só onde ela tem papel: o nome do café, os títulos e os
  /// números da receita. Um peso só, o 600.
  static const serif = 'Fraunces';

  /// [style] com a serifa, no peso dela: para os números de uma receita
  /// ("15 g → 39,1 g em 27 s") num lugar que usa um estilo sem serifa.
  static TextStyle? numbers(TextStyle? style) =>
      style?.copyWith(fontFamily: serif, fontWeight: FontWeight.w600);

  /// O texto de um estilo do Material 3 com a serifa (títulos).
  static TextStyle? _serif(TextStyle? style, {double? size}) => style?.copyWith(
    fontFamily: serif,
    fontWeight: FontWeight.w600,
    fontSize: size,
    letterSpacing: -0.1,
  );

  /// A tipografia do app a partir da do Material 3 ([base], já com a
  /// [sans] em tudo): os títulos grandes passam para a [serif], com
  /// tamanhos fixos (o nome do café no detalhe é o `headlineSmall`, 28; o
  /// nome no cartão e o título da barra, o `titleLarge`, 20).
  static TextTheme textTheme(TextTheme base) => base.copyWith(
    displayLarge: _serif(base.displayLarge),
    displayMedium: _serif(base.displayMedium),
    displaySmall: _serif(base.displaySmall),
    headlineLarge: _serif(base.headlineLarge),
    headlineMedium: _serif(base.headlineMedium),
    headlineSmall: _serif(base.headlineSmall, size: 28),
    titleLarge: _serif(base.titleLarge, size: 20),
  );

  /// As licenças das fontes (SIL OFL), na tela de licenças do Flutter.
  static void registerLicenses() => LicenseRegistry.addLicense(licenses);

  @visibleForTesting
  static Stream<LicenseEntry> licenses() async* {
    for (final (name, file) in [
      ('Fraunces', 'OFL-Fraunces.txt'),
      ('Inter', 'OFL-Inter.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([name], text);
    }
  }
}
