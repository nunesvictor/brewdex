import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// As extrações de um grão, da mais recente para a mais antiga.
class ShotList extends StatelessWidget {
  const ShotList({
    required this.beanId,
    required this.data,
    this.references = const {},
    super.key,
  });

  final String beanId;
  final BrewData data;

  /// As referências do grão (uma por método), marcadas na lista.
  final Set<String> references;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shots = shotsOfBeanNewestFirst(data, beanId);
    if (shots.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Text(l10n.shotsEmptyTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              l10n.shotsEmptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    // A dica de dial-in (#78) vai na mais recente de cada método.
    final latest = <BrewMethod>{};
    return Column(
      children: [
        for (final shot in shots)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ShotCard(
              shot: shot,
              data: data,
              isReference: references.contains(shot.id),
              showTip: latest.add(shot.method),
            ),
          ),
      ],
    );
  }
}

enum _Action { reference, edit, delete }

class ShotCard extends ConsumerWidget {
  const ShotCard({
    required this.shot,
    required this.data,
    this.isReference = false,
    this.showTip = false,
    super.key,
  });

  final Shot shot;
  final BrewData data;
  final bool isReference;

  /// A mais recente do método: mostra a dica de dial-in, se houver (#78).
  final bool showTip;

  bool get _ground => beanById(data, shot.beanId)?.ground ?? false;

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
      await runSave(
        context,
        () => ref.read(shotActionsProvider).delete(shot.id),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final setup = shotSetup(l10n, data, shot);
    final now = ref.watch(clockProvider)();
    final highlight = AppColors.of(context).highlight;
    return Card(
      margin: EdgeInsets.zero,
      // A referência ganha um contorno dourado.
      shape: isReference
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: highlight, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        shotRecipeText(l10n, shot),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(formatRatio(l10n, shot.ratio), style: muted),
                      // O coado ganha a marca; o espresso é a maioria (#63).
                      if (shot.method == BrewMethod.pourOver)
                        _MethodTag(methodLabel(l10n, shot.method)),
                      if (isReference) const ReferenceBadge(small: true),
                    ],
                  ),
                  if (setup != null) Text(setup, style: muted),
                  // A degustação (#76): os sabores e os atributos marcados.
                  if (flavorsLine(l10n, shot.flavors) case final flavors
                      when flavors.isNotEmpty)
                    Text(flavors),
                  if (tasteLine(l10n, shot) case final taste
                      when taste.isNotEmpty)
                    Text(taste, style: muted.copyWith(fontSize: 12)),
                  const SizedBox(height: 2),
                  if (isTasted(shot))
                    Row(
                      children: [
                        _Stars(rating: shot.rating),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            shotWhen(l10n, shot.createdAt, now),
                            style: muted.copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    // Ainda sem avaliação (#88): o botão leva até ela.
                    Text(
                      '${shotWhen(l10n, shot.createdAt, now)} · '
                      '${l10n.shotUntasted}',
                      style: muted.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    FilledButton.tonalIcon(
                      onPressed: () => context.openInApp(
                        Routes.tasteShot(shot.beanId, shot.id),
                      ),
                      icon: const Icon(Icons.star_border, size: 18),
                      label: Text(l10n.shotTaste),
                    ),
                  ],
                  if (shot.notes case final notes?) ...[
                    const SizedBox(height: 4),
                    Text(notes),
                  ],
                  if (showTip ? dialInAdvice(shot, ground: _ground) : null
                      case final advice?) ...[
                    const SizedBox(height: 8),
                    DialInTipBox(advice: advice, method: shot.method),
                  ],
                ],
              ),
            ),
            PopupMenuButton<_Action>(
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
                    title: Text(
                      isReference ? l10n.referenceUnset : l10n.referenceUse,
                    ),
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
            ),
          ],
        ),
      ),
    );
  }
}

/// A nota em estrelas, ou "sem nota".
class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final int? rating;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rating = this.rating;
    if (rating == null) {
      return Text(
        l10n.shotNoRating,
        style: TextStyle(
          fontSize: 13,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    final color = AppColors.of(context).highlight;
    // Um nó próprio: o leitor de tela diz "4 estrelas", não cinco ícones.
    return Semantics(
      container: true,
      label: l10n.shotRatingLabel(rating),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star : Icons.star_border,
              size: 16,
              color: color,
            ),
        ],
      ),
    );
  }
}

/// A marca do método na extração ("Coado").
class _MethodTag extends StatelessWidget {
  const _MethodTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: scheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
