import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Mostra [builder] com os dados carregados; enquanto carrega, um
/// indicador; se a leitura falhou, o motivo (os dados não são apagados).
class BrewDataView extends ConsumerWidget {
  const BrewDataView({required this.builder, super.key});

  final Widget Function(BuildContext context, BrewData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(brewDataProvider)) {
        AsyncData(:final value) => builder(context, value),
        AsyncError(:final error) => DataErrorMessage(error: error),
        _ => const Center(child: CircularProgressIndicator()),
      };
}

class DataErrorMessage extends StatelessWidget {
  const DataErrorMessage({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final detail = switch (error) {
      DataFailure(problem: DataProblem.newerVersion) => l10n.dataNewerVersion,
      DataFailure(problem: DataProblem.unreadable) => l10n.dataUnreadable,
      _ => l10n.dataUnknownError,
    };
    // Rola: com fonte grande ou tela baixa, o texto não pode estourar.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(
              l10n.dataLoadError,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
