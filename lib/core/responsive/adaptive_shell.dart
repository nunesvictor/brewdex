import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Casca de navegação: barra embaixo no celular, rail à esquerda nas telas
/// maiores. Cada destino é um ramo do `StatefulShellRoute`, com a própria
/// pilha de telas (voltar a uma aba a mostra como estava). Do iShinyDex.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Tocar na aba em que já se está volta ao começo dela.
  void _goTo(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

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
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _goTo,
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: d.icon,
                selectedIcon: d.selected,
                label: d.label,
              ),
          ],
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
