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

  /// Cafeteria artesanal, a identidade da v1.0 (#140, aprovada em
  /// 2026-12-23): papel creme e tinta de café no claro; café torrado e
  /// tinta creme no escuro. A ação (botões, botão flutuante) é a cor da
  /// tinta no claro e a da crema no escuro; o dourado continua só para a
  /// receita de referência. Sucedeu a A · Creme (#4).
  static const cafeteria = AppPalette(
    id: 'cafeteria',
    light: PaletteColors(
      primary: Color(0xFF3B271B),
      onPrimary: Color(0xFFF6ECDD),
      primaryContainer: Color(0xFFEADCC9),
      onPrimaryContainer: Color(0xFF2B1A0E),
      secondaryContainer: Color(0xFFD9C2A6),
      onSecondaryContainer: Color(0xFF2E2018),
      surface: Color(0xFFF3E9DA),
      onSurface: Color(0xFF2E2018),
      onSurfaceVariant: Color(0xFF6B5240),
      outline: Color(0xFF8C7360),
      outlineVariant: Color(0xFFDCCAB4),
      surfaceContainerLow: Color(0xFFFBF6EE),
      surfaceContainer: Color(0xFFEADCC9),
      surfaceContainerHigh: Color(0xFFE6D7C3),
      surfaceContainerHighest: Color(0xFFDFCDB6),
      inverseSurface: Color(0xFF3B271B),
      onInverseSurface: Color(0xFFF6ECDD),
      inversePrimary: Color(0xFFD9B07A),
      label: Color(0xFF9A6B3F),
      coffee: Color(0xFF4A2A17),
      crema: Color(0xFFC08043),
      bean: Color(0xFF6B3E22),
      highlight: Color(0xFF8A6A2F),
      highlightContainer: Color(0xFFF1E3C2),
      onHighlightContainer: Color(0xFF5E4515),
    ),
    dark: PaletteColors(
      primary: Color(0xFFD9B07A),
      onPrimary: Color(0xFF1C1511),
      primaryContainer: Color(0xFF4A3828),
      onPrimaryContainer: Color(0xFFF0E3D2),
      secondaryContainer: Color(0xFF4A3828),
      onSecondaryContainer: Color(0xFFF0E3D2),
      surface: Color(0xFF1C1511),
      onSurface: Color(0xFFF0E3D2),
      onSurfaceVariant: Color(0xFFBFA88E),
      outline: Color(0xFF8F7A66),
      outlineVariant: Color(0xFF45362B),
      surfaceContainerLow: Color(0xFF271D17),
      surfaceContainer: Color(0xFF241B15),
      surfaceContainerHigh: Color(0xFF30251D),
      surfaceContainerHighest: Color(0xFF3A2D24),
      inverseSurface: Color(0xFFF0E3D2),
      onInverseSurface: Color(0xFF2A1F18),
      inversePrimary: Color(0xFF3B271B),
      label: Color(0xFFD2A06A),
      coffee: Color(0xFF5A331B),
      crema: Color(0xFFC08043),
      bean: Color(0xFF8A5530),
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
    required this.label,
    required this.coffee,
    required this.crema,
    required this.bean,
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
  final Color label;
  final Color coffee;
  final Color crema;
  final Color bean;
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
    label: label,
    coffee: coffee,
    crema: crema,
    bean: bean,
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
    required this.label,
    required this.coffee,
    required this.crema,
    required this.bean,
    required this.highlight,
    required this.highlightContainer,
    required this.onHighlightContainer,
  });

  /// Os rótulos em caixa alta (o torrefador, o nome de uma seção) e os
  /// selos de estado do grão: a cor de "carimbo" do tema.
  final Color label;

  /// As ilustrações de café (#141): o café (na jarra, na prensa), a crema
  /// do espresso e o grão.
  final Color coffee;
  final Color crema;
  final Color bean;

  /// O destaque: a receita de referência do grão (selo e estrela).
  final Color highlight;
  final Color highlightContainer;
  final Color onHighlightContainer;

  /// As cores do tema em volta de [context]; sem a extensão (um teste que
  /// monta um `MaterialApp` cru), as da paleta padrão.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ??
      AppPalette.cafeteria.of(Theme.of(context).brightness).extension;

  @override
  AppColors copyWith({
    Color? label,
    Color? coffee,
    Color? crema,
    Color? bean,
    Color? highlight,
    Color? highlightContainer,
    Color? onHighlightContainer,
  }) => AppColors(
    label: label ?? this.label,
    coffee: coffee ?? this.coffee,
    crema: crema ?? this.crema,
    bean: bean ?? this.bean,
    highlight: highlight ?? this.highlight,
    highlightContainer: highlightContainer ?? this.highlightContainer,
    onHighlightContainer: onHighlightContainer ?? this.onHighlightContainer,
  );

  @override
  AppColors lerp(AppColors? other, double t) => other == null
      ? this
      : AppColors(
          label: Color.lerp(label, other.label, t)!,
          coffee: Color.lerp(coffee, other.coffee, t)!,
          crema: Color.lerp(crema, other.crema, t)!,
          bean: Color.lerp(bean, other.bean, t)!,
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
