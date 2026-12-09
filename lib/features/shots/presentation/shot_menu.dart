import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum _Action { reference, edit, delete }

/// O ⋯ de uma extração: referência, editar preparo e excluir. No cartão e
/// no detalhe da extração (#87).
class ShotMenuButton extends ConsumerWidget {
  const ShotMenuButton({
    required this.shot,
    required this.data,
    required this.isReference,
    this.onDeleted,
    super.key,
  });

  final Shot shot;
  final BrewData data;
  final bool isReference;

  /// Depois de excluir (o detalhe sai da tela).
  final VoidCallback? onDeleted;

  /// Marca (ou desmarca) como referência, sem confirmação: o aviso tem
  /// Desfazer, que volta à referência de antes.
  Future<void> _toggleReference(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(beanActionsProvider);
    final previous = switch (beanById(data, shot.beanId)) {
      final bean? => bean.references[shot.method],
      null => null,
    };
    final next = isReference ? null : shot.id;
    final saved = await runSave(
      context,
      () => actions.markReference(shot.beanId, shot.method, next),
    );
    if (!saved) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          next == null ? l10n.referenceRemoved : l10n.referenceMarked,
        ),
        // Com um botão, o Flutter deixa o aviso na tela até alguém tocar
        // nele (persist); um Desfazer some sozinho depois de alguns
        // segundos (#25).
        persist: false,
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () =>
              actions.markReference(shot.beanId, shot.method, previous),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shotDeleteTitle),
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
      final deleted = await runSave(
        context,
        () => ref.read(shotActionsProvider).delete(shot.id),
      );
      if (deleted) onDeleted?.call();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final highlight = AppColors.of(context).highlight;
    return PopupMenuButton<_Action>(
      tooltip: l10n.shotActions,
      onSelected: (action) => switch (action) {
        _Action.reference => _toggleReference(context, ref),
        _Action.edit => context.openInApp(
          Routes.editShot(shot.beanId, shot.id),
        ),
        _Action.delete => _delete(context, ref),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _Action.reference,
          child: ListTile(
            leading: Icon(
              isReference ? Icons.star : Icons.star_border,
              color: highlight,
            ),
            title: Text(isReference ? l10n.referenceUnset : l10n.referenceUse),
          ),
        ),
        PopupMenuItem(
          value: _Action.edit,
          child: ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.shotEditBrew),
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
    );
  }
}
