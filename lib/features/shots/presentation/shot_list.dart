import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// As extrações de um grão, da mais recente para a mais antiga.
class ShotList extends StatelessWidget {
  const ShotList({required this.beanId, required this.data, super.key});

  final String beanId;
  final BrewData data;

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
    return Column(
      children: [
        for (final shot in shots)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ShotCard(shot: shot, data: data),
          ),
      ],
    );
  }
}

enum _Action { edit, delete }

class ShotCard extends ConsumerWidget {
  const ShotCard({required this.shot, required this.data, super.key});

  final Shot shot;
  final BrewData data;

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
    final grinder = grinderById(data, shot.grinderId);
    final grind = switch ((grinder, shot.grindSetting)) {
      (final g?, final s?) => l10n.shotGrinderAt(g.name, s),
      (final g?, null) => g.name,
      (null, final s?) => l10n.shotGrindOnly(s),
      (null, null) => null,
    };
    final now = ref.watch(clockProvider)();
    return Card(
      margin: EdgeInsets.zero,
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
                        l10n.shotRecipe(
                          formatGrams(l10n, shot.doseGrams),
                          formatGrams(l10n, shot.yieldGrams),
                          shot.timeSeconds,
                        ),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(formatRatio(l10n, shot.ratio), style: muted),
                    ],
                  ),
                  if (grind != null) Text(grind, style: muted),
                  const SizedBox(height: 2),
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
                  ),
                  if (shot.notes case final notes?) ...[
                    const SizedBox(height: 4),
                    Text(notes),
                  ],
                ],
              ),
            ),
            PopupMenuButton<_Action>(
              tooltip: l10n.shotActions,
              onSelected: (action) => switch (action) {
                _Action.edit => context.go(
                  Routes.editShot(shot.beanId, shot.id),
                ),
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
