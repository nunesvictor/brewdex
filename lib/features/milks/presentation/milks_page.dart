import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/widgets/confirm_sheet.dart';
import 'package:brewdex/core/widgets/empty_state.dart';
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
      floatingActionButtonLocation: barActionLocation(context),
      floatingActionButton: hasMilks
          ? BarAction(
              label: l10n.milkNew,
              onPressed: () => createMilk(context, ref),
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
    return EmptyState(
      title: l10n.milksEmptyTitle,
      body: l10n.milksEmptyBody,
      action: l10n.milkNew,
      onAction: onCreate,
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.data});

  final BrewData data;

  @override
  Widget build(BuildContext context) {
    final milks = milksByName(data);
    return ListView(
      // Espaço embaixo para a barra e o botão não cobrirem o último (#180).
      padding: EdgeInsets.fromLTRB(16, 4, 16, listBottom(context, fab: true)),
      children: [
        // Um cartão só, com uma linha por item, como em Ajustes (v1.0.1).
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < milks.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _MilkTile(
                      milk: milks[i],
                      shots: shotsWithMilk(data, milks[i].id),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _Action { edit, delete }

class _MilkTile extends ConsumerWidget {
  const _MilkTile({required this.milk, required this.shots});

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
    final confirmed = await confirmSheet(
      context,
      title: l10n.milkDeleteTitle(milk.name),
      // Em uso, avisa: as extrações ficam sem leite cadastrado.
      body: shots > 0 ? l10n.milkDeleteInUse(shots) : null,
      action: l10n.actionDelete,
    );
    if (confirmed && context.mounted) {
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
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: const Icon(Icons.water_drop_outlined),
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
    );
  }
}
