import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:brewdex/features/shots/presentation/shot_list.dart';
import 'package:brewdex/features/shots/presentation/shot_menu.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A extração inteira (#87): o preparo e a avaliação, com o comentário
/// completo e a dica de dial-in. O cartão da lista mostra só o resumo.
class ShotDetailPage extends StatelessWidget {
  const ShotDetailPage({
    required this.beanId,
    required this.shotId,
    this.openedInApp = false,
    super.key,
  });

  final String beanId;
  final String shotId;

  /// Aberta de dentro do app: excluir volta no histórico (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => BrewDataView(
    builder: (context, data) =>
        switch ((beanById(data, beanId), shotById(data, shotId))) {
          (final bean?, final shot?) when shot.beanId == bean.id => _Detail(
            data: data,
            bean: bean,
            shot: shot,
            openedInApp: openedInApp,
          ),
          _ => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(context.l10n.shotNotFound)),
          ),
        },
  );
}

class _Detail extends ConsumerWidget {
  const _Detail({
    required this.data,
    required this.bean,
    required this.shot,
    required this.openedInApp,
  });

  final BrewData data;
  final Bean bean;
  final Shot shot;
  final bool openedInApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final isReference = bean.references[shot.method] == shot.id;
    final now = ref.watch(clockProvider)();
    const none = '—';
    final espresso = shot.method == BrewMethod.espresso;
    final basket = [
      if (shot.basketSize case final size?) basketSizeLabel(l10n, size),
      if (shot.basketWall case final wall?) basketWallShort(l10n, wall),
    ].join(', ');
    final flavors = Flavor.fromIds(shot.flavors);
    return Scaffold(
      appBar: AppBar(
        actions: [
          ShotMenuButton(
            shot: shot,
            data: data,
            isReference: isReference,
            // A extração excluída não fica no histórico (#51).
            onDeleted: () => context.leave(
              ref,
              Routes.bean(bean.id),
              openedInApp: openedInApp,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    [
                      beanTitle(bean),
                      methodLabel(l10n, shot.method),
                      shotWhen(l10n, shot.createdAt, now),
                    ].join(' · '),
                    style: muted,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    shotRecipeText(l10n, shot),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${l10n.shotRatioLabel} '
                        '${formatRatio(l10n, shot.ratio)}',
                        style: muted,
                      ),
                      // O estilo, quando não é o normal (#131).
                      if (shot.style case final style?
                          when espresso && style != EspressoStyle.normal)
                        Text(styleLabel(l10n, style), style: muted),
                      if (isReference) const ReferenceBadge(small: true),
                      // Comparar com outra do grão e do método (#95).
                      if (compareCandidates(data, shot).isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final id = await pickCompareShot(
                              context,
                              data: data,
                              bean: bean,
                              shot: shot,
                              now: now,
                            );
                            if (id != null && context.mounted) {
                              context.openInApp(
                                Routes.compareShots(bean.id, shot.id, id),
                              );
                            }
                          },
                          icon: const Icon(Icons.compare_arrows, size: 18),
                          label: Text(l10n.shotCompare),
                        ),
                    ],
                  ),
                  _Section(title: l10n.shotDetailBrew),
                  if (espresso && shot.espressoStyle != EspressoStyle.normal)
                    _Row(
                      label: l10n.shotStyleLabel,
                      value: styleLabel(l10n, shot.espressoStyle),
                    ),
                  // Pó de pacote não tem moedor nem regulagem (#64, #85).
                  if (!bean.ground) ...[
                    _Row(
                      label: l10n.shotGrinderLabel,
                      value: grinderById(data, shot.grinderId)?.name ?? none,
                    ),
                    _Row(
                      label: l10n.shotGrindLabel,
                      value: shot.grindSetting ?? none,
                    ),
                  ],
                  if (espresso)
                    _Row(
                      label: l10n.shotBasketTitle,
                      value: basket.isEmpty ? none : basket,
                    ),
                  _Row(
                    label: l10n.shotDetailTemperature,
                    value: switch (shot.temperatureC) {
                      final t? => '$t °C',
                      null => none,
                    },
                  ),
                  // A bebida com leite (#94), entre o preparo e a avaliação.
                  if (shot.drink case final drink?) ...[
                    _Section(title: l10n.shotDrinkLabel),
                    _Row(
                      label: l10n.shotDrinkLabel,
                      value: drinkLabel(l10n, drink),
                    ),
                    // Com água (#132): a água no lugar do leite e da espuma.
                    if (isWaterDrink(drink))
                      _Row(
                        label: waterLabel(l10n, drink),
                        value: switch (shot.waterMl) {
                          final water? => '$water ml',
                          null => none,
                        },
                      )
                    else ...[
                      _Row(
                        label: l10n.shotMilkLabel,
                        value: switch ([
                          if (shot.milkAmount case final amount?)
                            formatMilk(l10n, amount, shot.milkUnit),
                          ?milkById(data, shot.milkId)?.name,
                        ]) {
                          [] => none,
                          final parts => parts.join(' · '),
                        },
                        note: switch (milkById(data, shot.milkId)) {
                          final milk? => milkDescription(l10n, milk),
                          null => null,
                        },
                      ),
                      _Row(
                        label: l10n.shotFoamLabel,
                        value: switch (shot.foam) {
                          final foam? => foamLabel(l10n, foam),
                          null => none,
                        },
                      ),
                    ],
                    // A dica de ajuste só some quando a bebida mascara o
                    // espresso: o leite (#94) e a tônica (#132).
                    if (!keepsDialIn(drink))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          drink == Drink.espressoTonic
                              ? l10n.shotTonicNoDialIn
                              : l10n.shotDrinkNoDialIn,
                          style: muted.copyWith(fontSize: 13),
                        ),
                      ),
                  ],
                  _Section(
                    title: l10n.shotDetailTasting,
                    action: TextButton.icon(
                      onPressed: () =>
                          context.openInApp(Routes.tasteShot(bean.id, shot.id)),
                      icon: Icon(
                        isTasted(shot)
                            ? Icons.edit_outlined
                            : Icons.star_border,
                        size: 18,
                      ),
                      label: Text(
                        isTasted(shot) ? l10n.actionEdit : l10n.shotTaste,
                      ),
                    ),
                  ),
                  if (!isTasted(shot))
                    Text(l10n.shotUntasted, style: muted)
                  else ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ShotStars(rating: shot.rating, size: 22),
                      ),
                    ),
                    for (final (attribute, level) in [
                      (TasteAttribute.acidity, shot.acidity),
                      (TasteAttribute.sweetness, shot.sweetness),
                      (TasteAttribute.bitterness, shot.bitterness),
                      (TasteAttribute.body, shot.body),
                    ])
                      _Row(
                        label: tasteAttributeLabel(l10n, attribute),
                        value: level == null
                            ? none
                            : tasteLevelLabel(l10n, attribute, level),
                      ),
                    if (flavors.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final flavor in flavors)
                              Chip(label: Text(flavorLabel(l10n, flavor))),
                          ],
                        ),
                      ),
                    if (shot.notes case final notes?)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(notes, style: theme.textTheme.bodyLarge),
                      ),
                  ],
                  if (dialInAdvice(shot, ground: bean.ground)
                      case final advice?) ...[
                    const SizedBox(height: 16),
                    DialInTipBox(advice: advice, shot: shot),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// O título de um bloco ("Preparo", "Avaliação"), com uma ação ao lado.
class _Section extends StatelessWidget {
  const _Section({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                letterSpacing: 0.6,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Uma linha "rótulo — valor", com um fio embaixo.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.note});

  final String label;
  final String value;

  /// Uma segunda linha, menor e em cinza, embaixo do valor (#123).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, textAlign: TextAlign.end),
                  if (note case final note?)
                    Text(
                      note,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
