import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// A barra flutuante do celular (#180): as abas numa pílula solta da borda
/// e, ao lado, o botão de ação da tela. Os dois encolhem quando a tela rola
/// para baixo e voltam quando ela rola para cima.
///
/// A casca ([BarScope]) guarda se a barra está cheia; cada tela põe o seu
/// [BarAction] como `floatingActionButton`, na posição [barActionLocation].
abstract final class FloatingBar {
  /// A altura da pílula e do botão.
  static const height = 64.0;

  /// O vão entre a pílula e as bordas da tela.
  static const margin = 16.0;

  /// O vão em cima da pílula, dentro da faixa da barra.
  static const top = 8.0;

  /// A largura que a pílula cheia tira do botão de ação: as margens, as
  /// duas abas de 72, os vãos de dentro e um vão de 12 até o botão.
  static const double besidePill = margin * 2 + 6 + 72 + 4 + 72 + 6 + 2 + 12;
}

/// Se a barra está cheia (`true`) ou encolhida. A casca do celular cria;
/// fora dela (tela larga, testes de um widget só), não há escopo.
class BarScope extends InheritedNotifier<ValueNotifier<bool>> {
  const BarScope({
    required ValueNotifier<bool> expanded,
    required super.child,
    super.key,
  }) : super(notifier: expanded);

  /// Cheia, encolhida, ou `null` sem barra flutuante (o botão é o de sempre).
  static bool? expandedOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BarScope>()?.notifier?.value;
}

/// A folga embaixo de uma lista: [base] mais o que a barra ocupa. No
/// celular, o botão de ação fica na faixa da barra, então a lista com botão
/// ([fab]) não precisa de espaço a mais para ele; na tela larga, precisa.
double listBottom(BuildContext context, {double base = 24, bool fab = false}) {
  final bar = MediaQuery.paddingOf(context).bottom;
  if (fab && !WindowSize.of(context).isCompact) return 96 + bar;
  return base + bar;
}

/// Onde fica o [BarAction]: no celular, ao lado da pílula, na mesma altura;
/// na tela larga, no canto de sempre.
FloatingActionButtonLocation barActionLocation(BuildContext context) =>
    BarScope.expandedOf(context) == null
    ? FloatingActionButtonLocation.endFloat
    : _BesideBar(MediaQuery.paddingOf(context).bottom);

@immutable
class _BesideBar extends FloatingActionButtonLocation {
  const _BesideBar(this.band);

  /// A faixa da barra, com a área segura do aparelho: o `padding` de baixo
  /// que a casca passa para a tela. O Scaffold não o entrega aqui (o
  /// `minInsets` de baixo é só o teclado), então a tela o lê do MediaQuery.
  final double band;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final x =
        geometry.scaffoldSize.width -
        geometry.minInsets.right -
        FloatingBar.margin -
        geometry.floatingActionButtonSize.width;
    // Na altura da pílula, que começa [FloatingBar.top] abaixo da faixa.
    final y = geometry.scaffoldSize.height - band + FloatingBar.top;
    return Offset(x, y);
  }

  @override
  bool operator ==(Object other) => other is _BesideBar && other.band == band;

  @override
  int get hashCode => band.hashCode;
}

/// O botão de ação da tela. Na barra flutuante, a pílula escura com "+" e o
/// texto, que encolhe para o círculo; na tela larga, o botão flutuante de
/// sempre.
class BarAction extends StatelessWidget {
  const BarAction({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final expanded = BarScope.expandedOf(context);
    if (expanded == null) {
      return FloatingActionButton.extended(
        // Em tela larga há dois botões flutuantes na tela (lista e
        // detalhe); sem tag, a troca de tela não tenta animá-los como o
        // mesmo botão.
        heroTag: null,
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: Text(label),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Material(
          color: scheme.primary,
          shape: const StadiumBorder(),
          elevation: 4,
          shadowColor: Colors.black54,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: ConstrainedBox(
                // O que sobra ao lado da pílula cheia, com um vão de 12.
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width - FloatingBar.besidePill,
                  minHeight: FloatingBar.height,
                  maxHeight: FloatingBar.height,
                ),
                child: Padding(
                  // 20 + 24 + 20: encolhido, um círculo do tamanho da pílula.
                  padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: scheme.onPrimary),
                      if (expanded) ...[
                        const SizedBox(width: 8),
                        // Em tela estreita, o texto diminui em vez de
                        // encostar na pílula.
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              maxLines: 1,
                              style: AppFonts.numbers(
                                TextStyle(
                                  fontSize: 16,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Um destino da pílula: o ícone solto, o escolhido e o nome.
typedef BarDestination = ({String label, Widget icon, Widget selected});

/// A pílula com as abas. Encolhida, só a aba atual, e tocar nela abre as
/// outras ([onExpand]).
class BarPill extends StatelessWidget {
  const BarPill({
    required this.destinations,
    required this.selectedIndex,
    required this.expanded,
    required this.onSelect,
    required this.onExpand,
    super.key,
  });

  final List<BarDestination> destinations;
  final int selectedIndex;
  final bool expanded;
  final ValueChanged<int> onSelect;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget tab(int i) {
      final d = destinations[i];
      final selected = i == selectedIndex;
      final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
      return Semantics(
        button: true,
        selected: selected,
        label: d.label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => expanded ? onSelect(i) : onExpand(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            // 72: com "Nova extração" ao lado, sobra um vão até em telas de
            // 375 de largura.
            width: expanded ? 72 : 52,
            height: 52,
            decoration: BoxDecoration(
              color: selected ? scheme.secondaryContainer : null,
              borderRadius: BorderRadius.circular(26),
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: color, size: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) d.selected else d.icon,
                  if (expanded)
                    Text(
                      d.label,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: Material(
        color: scheme.surfaceContainerLow,
        elevation: 4,
        shadowColor: Colors.black54,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                for (var i = 0; i < destinations.length; i++)
                  if (expanded || i == selectedIndex) tab(i),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
