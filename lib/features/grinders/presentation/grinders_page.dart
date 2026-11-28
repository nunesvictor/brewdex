import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/grinders/grinders_providers.dart';
import 'package:brewdex/features/grinders/presentation/grinder_name_dialog.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes → Moedores. No celular, uma tela própria; em tela larga, a lista
/// fica ao lado de Ajustes ([SettingsPage]).
class GrindersPage extends StatelessWidget {
  const GrindersPage({super.key});

  @override
  Widget build(BuildContext context) => WindowSize.of(context).isCompact
      ? const GrindersPane()
      : const SettingsPage();
}

/// A lista de moedores com o botão de novo moedor.
class GrindersPane extends ConsumerWidget {
  const GrindersPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hasGrinders =
        ref.watch(brewDataProvider).value?.grinders.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.grindersTitle)),
      body: BrewDataView(
        builder: (context, data) => data.grinders.isEmpty
            ? _Empty(onCreate: () => _create(context, ref))
            : _List(data: data),
      ),
      // Na lista vazia, o convite já tem o botão.
      floatingActionButton: hasGrinders
          ? FloatingActionButton.extended(
              onPressed: () => _create(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.grinderNew),
            )
          : null,
    );
  }
}

Future<void> _create(BuildContext context, WidgetRef ref) async {
  final name = await showGrinderNameDialog(
    context,
    title: context.l10n.grinderNew,
    check: (name) =>
        checkGrinderName(ref.read(brewDataProvider).requireValue, name),
  );
  if (name == null || !context.mounted) return;
  await _save(context, () => ref.read(grinderActionsProvider).create(name));
}

/// Roda [action]; se a gravação falhar, avisa (os dados voltam sozinhos ao
/// que estavam).
Future<void> _save(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.l10n.saveError;
  try {
    await action();
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.coffee_maker_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(l10n.grindersEmptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.grindersEmptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onCreate, child: Text(l10n.grinderNew)),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.data});

  final BrewData data;

  @override
  Widget build(BuildContext context) {
    final grinders = grindersByName(data);
    return ListView.separated(
      // Espaço embaixo para o botão flutuante não cobrir o último.
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: grinders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _GrinderCard(
            grinder: grinders[i],
            shots: shotsWithGrinder(data, grinders[i].id),
          ),
        ),
      ),
    );
  }
}

enum _Action { rename, delete }

class _GrinderCard extends ConsumerWidget {
  const _GrinderCard({required this.grinder, required this.shots});

  final Grinder grinder;
  final int shots;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final name = await showGrinderNameDialog(
      context,
      title: context.l10n.grinderRenameTitle,
      initial: grinder.name,
      check: (name) => checkGrinderName(
        ref.read(brewDataProvider).requireValue,
        name,
        exceptId: grinder.id,
      ),
    );
    if (name == null || !context.mounted) return;
    await _save(
      context,
      () => ref.read(grinderActionsProvider).rename(grinder.id, name),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    if (shots > 0) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.grinderInUseTitle(grinder.name)),
          content: Text(l10n.grinderInUseBody(shots)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.actionOk),
            ),
          ],
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.grinderDeleteTitle(grinder.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && context.mounted) {
      await _save(
        context,
        () => ref.read(grinderActionsProvider).delete(grinder.id),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        title: Text(grinder.name),
        subtitle: Text(l10n.grinderShotCount(shots)),
        trailing: PopupMenuButton<_Action>(
          tooltip: l10n.grinderActions(grinder.name),
          onSelected: (action) => switch (action) {
            _Action.rename => _rename(context, ref),
            _Action.delete => _delete(context, ref),
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _Action.rename,
              child: ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.actionRename),
              ),
            ),
            PopupMenuItem(
              value: _Action.delete,
              child: ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.actionDelete),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
