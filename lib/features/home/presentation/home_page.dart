import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:material_ui/material_ui.dart';

/// Tela inicial provisória (#2): só para o esqueleto ter o que mostrar.
/// Some quando a lista de grãos (#7) virar a tela inicial.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Em tela larga, o ícone cresce: a mesma tela, testada nos dois tamanhos.
    final iconSize = WindowSize.of(context).isCompact ? 64.0 : 96.0;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.coffee,
                size: iconSize,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.homeMessage,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
