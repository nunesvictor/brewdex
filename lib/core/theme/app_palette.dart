import 'package:material_ui/material_ui.dart';

/// As cores de um tema do app.
///
/// A paleta é dado, não código: o `AppTheme` monta o `ThemeData` a partir de
/// qualquer [AppPalette], e os widgets só leem as cores do tema
/// (`Theme.of(context).colorScheme`). Trocar a identidade visual é trocar a
/// constante aqui.
@immutable
class AppPalette {
  const AppPalette({required this.id, required this.seed});

  /// Identificador estável (para guardar a escolha, se um dia houver temas).
  final String id;

  /// A cor-semente: o Material 3 gera o esquema inteiro, claro e escuro, a
  /// partir dela.
  final Color seed;

  ColorScheme scheme(Brightness brightness) =>
      ColorScheme.fromSeed(seedColor: seed, brightness: brightness);

  /// Provisória (#2): marrom de café. A identidade definitiva sai do mock
  /// da #4.
  static const coffee = AppPalette(id: 'coffee', seed: Color(0xFF6F4E37));
}
