import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:material_ui/material_ui.dart';

/// A tela vazia de uma lista (v1.0.1, #171): a xícara, o título na serifa,
/// a frase e o botão grande para cadastrar o primeiro.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
    super.key,
  });

  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: CoffeeArtView(CoffeeArt.espresso, width: 120),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppFonts.numbers(theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              BigButton(label: action, onPressed: onAction),
            ],
          ),
        ),
      ),
    );
  }
}
