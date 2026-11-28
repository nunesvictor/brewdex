import 'package:material_ui/material_ui.dart';

/// As cores de um tema do app, no claro e no escuro.
///
/// A paleta é dado, não código: o `AppTheme` monta o `ThemeData` a partir
/// de qualquer [AppPalette], e os widgets só leem as cores do tema
/// (`ColorScheme` e [AppColors]). Trocar a identidade visual é trocar a
/// constante aqui. Mesma estrutura da paleta do iShinyDex.
@immutable
class AppPalette {
  const AppPalette({required this.id, required this.light, required this.dark});

  /// Identificador estável (para guardar a escolha, se um dia houver temas).
  final String id;
  final PaletteColors light;
  final PaletteColors dark;

  PaletteColors of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// A · Creme, a identidade do BrewDex (#4, aprovada em 2026-11-28): fundo
  /// creme, como papel de saco de café; marrom nas ações; dourado escuro só
  /// para destacar a receita de referência.
  static const creme = AppPalette(
    id: 'creme',
    light: PaletteColors(
      primary: Color(0xFF6F4E37),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFEAD9C8),
      onPrimaryContainer: Color(0xFF2B1A0E),
      secondaryContainer: Color(0xFFEAD9C8),
      onSecondaryContainer: Color(0xFF2B1A0E),
      surface: Color(0xFFFBF7F2),
      onSurface: Color(0xFF221A15),
      onSurfaceVariant: Color(0xFF5C4F46),
      outline: Color(0xFF8C7B6E),
      outlineVariant: Color(0xFFE3D8CC),
      surfaceContainerLow: Color(0xFFF3ECE3),
      surfaceContainer: Color(0xFFF3ECE3),
      surfaceContainerHigh: Color(0xFFEDE4D9),
      surfaceContainerHighest: Color(0xFFE6DCCF),
      inverseSurface: Color(0xFF382E28),
      onInverseSurface: Color(0xFFF7EEE6),
      inversePrimary: Color(0xFFD9B79A),
      highlight: Color(0xFF8A6A2F),
      highlightContainer: Color(0xFFF1E3C2),
      onHighlightContainer: Color(0xFF5E4515),
    ),
    dark: PaletteColors(
      primary: Color(0xFFD9B79A),
      onPrimary: Color(0xFF3A2514),
      primaryContainer: Color(0xFF563A27),
      onPrimaryContainer: Color(0xFFF6E6D8),
      secondaryContainer: Color(0xFF563A27),
      onSecondaryContainer: Color(0xFFF6E6D8),
      surface: Color(0xFF1A1512),
      onSurface: Color(0xFFEDE3DA),
      onSurfaceVariant: Color(0xFFC4B5A8),
      outline: Color(0xFF8F8075),
      outlineVariant: Color(0xFF4A3F37),
      surfaceContainerLow: Color(0xFF241E1A),
      surfaceContainer: Color(0xFF241E1A),
      surfaceContainerHigh: Color(0xFF2E2722),
      surfaceContainerHighest: Color(0xFF3A322C),
      inverseSurface: Color(0xFFEDE3DA),
      onInverseSurface: Color(0xFF2A221D),
      inversePrimary: Color(0xFF6F4E37),
      highlight: Color(0xFFE3C27E),
      highlightContainer: Color(0xFF4A3A1C),
      onHighlightContainer: Color(0xFFE3C27E),
    ),
  );
}

/// As cores de um lado (claro ou escuro) de uma [AppPalette].
@immutable
class PaletteColors {
  const PaletteColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
    required this.highlight,
    required this.highlightContainer,
    required this.onHighlightContainer,
  });

  /// Ações: botões, botão flutuante, campo em foco.
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;

  /// Pílula do item escolhido na navegação e filtros marcados.
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  /// O fundo das telas e o texto sobre ele.
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  /// Cartões (o mais claro) até o fundo dos campos (o mais forte).
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;

  /// Os avisos embaixo da tela (SnackBar): o contrário do tema.
  final Color inverseSurface;
  final Color onInverseSurface;
  final Color inversePrimary;

  /// As cores fora do `ColorScheme` (ver [AppColors]).
  final Color highlight;
  final Color highlightContainer;
  final Color onHighlightContainer;

  /// O `ColorScheme` do Material 3. O que a paleta não define (secundária,
  /// terciária, erro...) sai do `fromSeed` com a [primary], na variante
  /// neutra, para não brigar com o creme.
  ColorScheme scheme(Brightness brightness) =>
      ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.neutral,
      ).copyWith(
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
        surfaceContainerLowest: surface,
        surfaceContainerLow: surfaceContainerLow,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
        inverseSurface: inverseSurface,
        onInverseSurface: onInverseSurface,
        inversePrimary: inversePrimary,
        // Sem a tinta marrom que o Material 3 põe nas superfícies elevadas.
        surfaceTint: onSurface,
      );

  AppColors get extension => AppColors(
    highlight: highlight,
    highlightContainer: highlightContainer,
    onHighlightContainer: onHighlightContainer,
  );
}

/// As cores do app que não têm papel no `ColorScheme` do Material 3. Ficam
/// no tema como `ThemeExtension`, então trocam com o claro e o escuro.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.highlight,
    required this.highlightContainer,
    required this.onHighlightContainer,
  });

  /// O destaque: a receita de referência do grão (selo e estrela).
  final Color highlight;
  final Color highlightContainer;
  final Color onHighlightContainer;

  /// As cores do tema em volta de [context]; sem a extensão (um teste que
  /// monta um `MaterialApp` cru), as da paleta padrão.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ??
      AppPalette.creme.of(Theme.of(context).brightness).extension;

  @override
  AppColors copyWith({
    Color? highlight,
    Color? highlightContainer,
    Color? onHighlightContainer,
  }) => AppColors(
    highlight: highlight ?? this.highlight,
    highlightContainer: highlightContainer ?? this.highlightContainer,
    onHighlightContainer: onHighlightContainer ?? this.onHighlightContainer,
  );

  @override
  AppColors lerp(AppColors? other, double t) => other == null
      ? this
      : AppColors(
          highlight: Color.lerp(highlight, other.highlight, t)!,
          highlightContainer: Color.lerp(
            highlightContainer,
            other.highlightContainer,
            t,
          )!,
          onHighlightContainer: Color.lerp(
            onHighlightContainer,
            other.onHighlightContainer,
            t,
          )!,
        );
}
