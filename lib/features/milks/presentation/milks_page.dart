import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/milks_providers.dart';
import 'package:brewdex/features/milks/presentation/milk_dialog.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes → Leites (#97), como os moedores: no celular, uma tela própria;
/// em tela larga, a lista fica ao lado de Ajustes.
class MilksPage extends StatelessWidget {
  const MilksPage({super.key});

  @override
  Widget build(BuildContext context) => WindowSize.of(context).isCompact
      ? const MilksPane()
      : const SettingsPage(pane: SettingsPane.milks);
}

/// Cadastra um leite novo pelo diálogo. Devolve o id, ou `null` se cancelou.
/// O preparo (#94) usa o mesmo caminho no "Novo leite…".
Future<String?> createMilk(BuildContext context, WidgetRef ref) async {
  final draft = await showMilkDialog(
    context,
    title: context.l10n.milkNew,
    check: (name) =>
        checkMilkName(ref.read(brewDataProvider).requireValue, name),
  );
  if (draft == null || !context.mounted) return null;
  String? id;
  await runSave(context, () async {
    id = await ref.read(milkActionsProvider).create(draft);
  });
  return id;
}

/// A lista de leites com o botão de novo leite.
class MilksPane extends ConsumerWidget {
  const MilksPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hasMilks =
        ref.watch(brewDataProvider).value?.milks.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.milksTitle)),
      body: BrewDataView(
        builder: (context, data) => data.milks.isEmpty
            ? _Empty(onCreate: () => createMilk(context, ref))
            : _List(data: data),
      ),
      // Na lista vazia, o convite já tem o botão.
      floatingActionButton: hasMilks
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => createMilk(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.milkNew),
            )
          : null,
    );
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
              Icons.water_drop_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(l10n.milksEmptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.milksEmptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onCreate, child: Text(l10n.milkNew)),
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
    final milks = milksByName(data);
    return ListView.separated(
      // Espaço embaixo para o botão flutuante não cobrir o último.
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: milks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _MilkCard(
            milk: milks[i],
            shots: shotsWithMilk(data, milks[i].id),
          ),
        ),
      ),
    );
  }
}

enum _Action { edit, delete }

class _MilkCard extends ConsumerWidget {
  const _MilkCard({required this.milk, required this.shots});

  final Milk milk;
  final int shots;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final draft = await showMilkDialog(
      context,
      title: context.l10n.milkEditTitle,
      initial: (
        name: milk.name,
        kind: milk.kind,
        lactoseFree: milk.lactoseFree,
      ),
      check: (name) => checkMilkName(
        ref.read(brewDataProvider).requireValue,
        name,
        exceptId: milk.id,
      ),
    );
    if (draft == null || !context.mounted) return;
    await runSave(
      context,
      () => ref.read(milkActionsProvider).edit(milk.id, draft),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.milkDeleteTitle(milk.name)),
        // Em uso, avisa: as extrações ficam sem leite cadastrado.
        content: shots > 0 ? Text(l10n.milkDeleteInUse(shots)) : null,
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
      await runSave(
        context,
        () => ref.read(milkActionsProvider).delete(milk.id),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final kind = milk.kind;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        title: Text(milk.name),
        subtitle: Text(
          capitalized(
            [
              if (kind != null) milkKindLabel(l10n, kind),
              if (milk.lactoseFree) l10n.milkLactoseFreeTag,
              l10n.grinderShotCount(shots),
            ].join(' · '),
          ),
        ),
        trailing: PopupMenuButton<_Action>(
          tooltip: l10n.milkActions(milk.name),
          onSelected: (action) => switch (action) {
            _Action.edit => _edit(context, ref),
            _Action.delete => _delete(context, ref),
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _Action.edit,
              child: ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.actionEdit),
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
