import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Casca de navegação: a barra flutuante no celular (#180), rail à esquerda
/// nas telas maiores. Cada destino é um ramo do `StatefulShellRoute`, com a própria
/// pilha de telas (voltar a uma aba a mostra como estava). Do iShinyDex.
class AdaptiveShell extends StatefulWidget {
  const AdaptiveShell({
    required this.navigationShell,
    this.location = '',
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  /// Onde o app está: trocar de tela devolve a barra flutuante ao tamanho
  /// cheio (#180).
  final String location;

  @override
  State<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<AdaptiveShell> {
  /// A barra flutuante cheia (`true`) ou encolhida pela rolagem (#180).
  final ValueNotifier<bool> _expanded = ValueNotifier(true);

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void didUpdateWidget(AdaptiveShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) _expanded.value = true;
  }

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  /// Tocar na aba em que já se está volta ao começo dela.
  void _goTo(int index) {
    _expanded.value = true;
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  /// Rolar para baixo encolhe a barra; para cima, ou chegar ao topo, a
  /// devolve. Só a rolagem vertical conta (as fileiras de opções rolam de
  /// lado). Muda uma vez por direção, não a cada pixel: é leve no Safari.
  bool _onScroll(ScrollUpdateNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final delta = n.scrollDelta ?? 0;
    if (n.metrics.pixels <= 0 || delta < -4) {
      _expanded.value = true;
    } else if (delta > 4 && n.metrics.pixels > 24) {
      _expanded.value = false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      (
        label: l10n.navBeans,
        // Um pouco maior que a engrenagem, como no mock: o grão é mais
        // estreito e pareceria menor no mesmo quadrado.
        icon: const BeanIcon(size: 26),
        // Escolhida, o mesmo grão cheio, como a engrenagem (#170).
        selected: const BeanIcon(size: 26, filled: true),
      ),
      (
        label: l10n.navSettings,
        icon: const Icon(Icons.settings_outlined),
        selected: const Icon(Icons.settings),
      ),
    ];
    if (WindowSize.of(context).isCompact) {
      // A barra flutuante (#180): a pílula das abas solta da borda, com a
      // tela rolando por baixo. A faixa dela vira o `padding` de baixo da
      // tela, para as listas terminarem acima dela.
      return BarScope(
        expanded: _expanded,
        child: Scaffold(
          extendBody: true,
          body: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: navigationShell,
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                FloatingBar.margin,
                FloatingBar.top,
                FloatingBar.margin,
                FloatingBar.margin,
              ),
              // Só a altura da pílula: sem o heightFactor, o Align
              // ocuparia a tela toda.
              child: Align(
                alignment: Alignment.centerLeft,
                heightFactor: 1,
                child: ValueListenableBuilder(
                  valueListenable: _expanded,
                  builder: (context, expanded, _) => BarPill(
                    destinations: destinations,
                    selectedIndex: navigationShell.currentIndex,
                    expanded: expanded,
                    onSelect: _goTo,
                    onExpand: () => _expanded.value = true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _goTo,
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: BeanIcon(
                    size: 28,
                    filled: true,
                    color: scheme.onPrimary,
                    semanticLabel: l10n.appTitle,
                  ),
                ),
              ),
            ),
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(
                  icon: d.icon,
                  selectedIcon: d.selected,
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
