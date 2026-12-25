import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:brewdex/features/shots/presentation/shot_list.dart';
import 'package:brewdex/features/shots/presentation/shot_menu.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/domain/balance.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/balance_slider.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A extração inteira (#87): o preparo e a avaliação, com o comentário
/// completo e a dica de ajuste. O cartão da lista mostra só o resumo.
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
    final espresso = shot.method == BrewMethod.espresso;
    final flavors = Flavor.fromIds(shot.flavors);
    final target = targetSeconds(shot.method, shot.espressoStyle);
    final basket = [
      if (shot.basketSize case final size?) basketSizeLabel(l10n, size),
      if (shot.basketWall case final wall?) basketWallShort(l10n, wall),
    ].join(', ');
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
        padding: EdgeInsets.fromLTRB(16, 0, 16, listBottom(context, base: 32)),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // O alto (#147): quando e o método, a receita grande, o
                  // grão, e o carimbo grande ao lado.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            MenuLabel(
                              '${shotWhen(l10n, shot.createdAt, now)} · '
                              '${methodLabel(l10n, shot.method)}',
                            ),
                            Text(
                              l10n.pourOverRecipe(
                                formatGramsShort(l10n, shot.doseGrams),
                                formatGramsShort(l10n, shot.yieldGrams),
                              ),
                              style: AppFonts.numbers(
                                theme.textTheme.headlineMedium,
                              ),
                            ),
                            Text(beanTitle(bean), style: muted),
                            if (isReference) ...[
                              const SizedBox(height: 4),
                              const ReferenceBadge(small: true),
                            ],
                          ],
                        ),
                      ),
                      if (shotStamp(shot) case final stamp?)
                        stampFor(l10n, stamp),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Box(
                    title: l10n.shotRecipeTitle,
                    children: [
                      RecipeRow(
                        label: espresso
                            ? l10n.shotDoseLabel
                            : l10n.pourOverDoseLabel,
                        value: formatGramsShort(l10n, shot.doseGrams),
                        detail: 'g',
                      ),
                      RecipeRow(
                        label: espresso
                            ? l10n.shotYieldLabel
                            : l10n.shotWaterLabel,
                        value: formatGramsShort(l10n, shot.yieldGrams),
                        detail: 'g · ${formatRatio(l10n, shot.ratio)}',
                      ),
                      RecipeRow(
                        label: shot.method == BrewMethod.frenchPress
                            ? l10n.shotSteepLabel
                            : l10n.shotTimeLabel,
                        value: switch (shot.timeSeconds) {
                          final t? when espresso => '$t',
                          final t? => formatMinSec(t),
                          null => '',
                        },
                        detail: espresso
                            ? 's · ${l10n.timerTarget(formatSecondsRange(target))}'
                            : l10n.timerTarget(
                                '${formatMinSec(target.min)}–'
                                '${formatMinSec(target.max)}',
                              ),
                      ),
                      // O estilo, quando não é o normal (#131).
                      if (espresso &&
                          shot.espressoStyle != EspressoStyle.normal)
                        RecipeRow(
                          label: l10n.shotStyleLabel,
                          value: styleLabel(l10n, shot.espressoStyle),
                        ),
                      // Pó de pacote não tem moedor nem regulagem (#64, #85).
                      if (!bean.ground)
                        RecipeRow(
                          label: l10n.shotGrindLabel,
                          value: shot.grindSetting ?? '',
                          detail: grinderById(data, shot.grinderId)?.name ?? '',
                        ),
                      if (espresso)
                        RecipeRow(label: l10n.shotBasketTitle, value: basket),
                      RecipeRow(
                        label: l10n.shotDetailTemperature,
                        value: '${shot.temperatureC ?? ''}',
                        detail: shot.temperatureC == null ? '' : '°C',
                      ),
                    ],
                  ),
                  // A bebida (#94, #132), entre a receita e a avaliação.
                  if (shot.drink case final drink?) ...[
                    const SizedBox(height: 12),
                    _Box(
                      title: l10n.shotDrinkLabel,
                      children: [
                        RecipeRow(
                          label: l10n.shotDrinkLabel,
                          value: drinkLabel(l10n, drink),
                        ),
                        // Com água: a água no lugar do leite e da espuma.
                        if (isWaterDrink(drink))
                          RecipeRow(
                            label: waterLabel(l10n, drink),
                            value: '${shot.waterMl ?? ''}',
                            detail: shot.waterMl == null ? '' : 'ml',
                          )
                        else ...[
                          RecipeRow(
                            label: l10n.shotMilkLabel,
                            value: switch (shot.milkAmount) {
                              final amount? => formatMilk(
                                l10n,
                                amount,
                                shot.milkUnit,
                              ),
                              null => '',
                            },
                            detail: milkById(data, shot.milkId)?.name ?? '',
                          ),
                          // O tipo do leite embaixo, menor (#123).
                          if (milkById(data, shot.milkId) case final milk?
                              when milkDescription(l10n, milk) != null)
                            Text(
                              milkDescription(l10n, milk)!,
                              style: muted.copyWith(fontSize: 12),
                            ),
                          RecipeRow(
                            label: l10n.shotFoamLabel,
                            value: switch (shot.foam) {
                              final foam? => foamLabel(l10n, foam),
                              null => '',
                            },
                          ),
                        ],
                        // A dica só some quando a bebida mascara o
                        // espresso: o leite (#94) e a tônica (#132).
                        if (!keepsDialIn(drink))
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 6),
                            child: Text(
                              drink == Drink.espressoTonic
                                  ? l10n.shotTonicNoTip
                                  : l10n.shotDrinkNoTip,
                              style: muted.copyWith(fontSize: 13),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  // "Como ficou" (#144, #147): o que foi tocado na avaliação.
                  _Box(
                    title: l10n.shotHowItWent,
                    action: TextButton(
                      onPressed: () =>
                          context.openInApp(Routes.tasteShot(bean.id, shot.id)),
                      child: Text(
                        isTasted(shot) ? l10n.actionEdit : l10n.shotTaste,
                      ),
                    ),
                    children: [
                      if (!isTasted(shot))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(l10n.shotUntasted, style: muted),
                        )
                      else ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ShotStars(rating: shot.rating, size: 24),
                        ),
                        if (Balance.of(shot.acidity, shot.bitterness)
                            case final balance?) ...[
                          const SizedBox(height: 8),
                          BalanceSlider(value: balance, onChanged: null),
                        ],
                        // A doçura e o corpo em palavras; a acidez e o
                        // amargor já estão no equilíbrio.
                        if ([
                              for (final (attribute, level) in [
                                (TasteAttribute.sweetness, shot.sweetness),
                                (TasteAttribute.body, shot.body),
                              ])
                                if (level != null)
                                  tastePhrase(l10n, attribute, level),
                            ]
                            case final words when words.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(words.join(' · ')),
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
                            child: Text(
                              notes,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                  if (dialInAdvice(shot, ground: bean.ground)
                      case final advice?) ...[
                    const SizedBox(height: 12),
                    DialInTipBox(advice: advice, shot: shot),
                  ],
                  const SizedBox(height: 16),
                  // Repetir e Comparar embaixo (#147).
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: BigButton(
                          label: l10n.referenceRepeat,
                          icon: Icons.replay,
                          onPressed: bean.archived
                              ? null
                              : () => context.openInApp(
                                  Routes.newShot(bean.id, from: shot.id),
                                ),
                        ),
                      ),
                      // Comparar com outra do grão e do método (#95).
                      if (compareCandidates(data, shot).isNotEmpty)
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(58),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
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
                            child: Text(l10n.shotCompare),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Um bloco do detalhe: o título de cardápio, uma ação ao lado e as linhas.
class _Box extends StatelessWidget {
  const _Box({required this.title, required this.children, this.action});

  final String title;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(child: MenuLabel(title)),
                ?action,
              ],
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}
