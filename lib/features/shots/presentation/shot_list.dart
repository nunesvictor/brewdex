import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_menu.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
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
    // A dica de ajuste (#78) vai na mais recente de cada método.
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

/// O cartão de uma extração (#87): só o que muda de uma xícara para outra.
/// Tocar abre o detalhe, com tudo.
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

  /// A mais recente do método: mostra a dica de ajuste, se houver (#78).
  final bool showTip;

  bool get _ground => beanById(data, shot.beanId)?.ground ?? false;

  /// O preparo: na referência, nada (o quadro dela já mostra); nas outras,
  /// só o que mudou em relação à referência ou à anterior; na primeira, o
  /// preparo inteiro.
  String? _setup(AppLocalizations l10n) {
    if (isReference) return null;
    return switch (setupBase(data, shot)) {
      final base? => shotSetupChanges(l10n, data, shot, base),
      null => shotSetup(l10n, data, shot),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final setup = _setup(l10n);
    final now = ref.watch(clockProvider)();
    final highlight = AppColors.of(context).highlight;
    final when = shotWhen(l10n, shot.createdAt, now);
    final taste = tasteLine(l10n, shot, notableOnly: true);
    final flavors = flavorsLine(l10n, shot.flavors);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      // A referência ganha um contorno dourado.
      shape: isReference
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: highlight, width: 2),
            )
          : null,
      child: InkWell(
        onTap: () => context.openInApp(Routes.shot(shot.beanId, shot.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cada extração com a ilustração do método, agora também o
              // espresso (#147).
              Padding(
                padding: const EdgeInsets.only(right: 12, top: 4),
                child: CoffeeArtView(
                  methodArt(shot.method),
                  width: 44,
                  semanticLabel: methodLabel(l10n, shot.method),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text(
                          shotRecipeText(l10n, shot),
                          style: AppFonts.numbers(theme.textTheme.titleMedium),
                        ),
                        Text(formatRatio(l10n, shot.ratio), style: muted),
                        // O estilo, quando não é o normal (#131).
                        if (shot.style case final style?
                            when shot.method == BrewMethod.espresso &&
                                style != EspressoStyle.normal)
                          _MethodTag(styleLabel(l10n, style)),
                        // A bebida com leite (#94): "Cappuccino · 125 g".
                        if (drinkTag(l10n, shot) case final tag?)
                          _MethodTag(tag),
                        if (isReference) const ReferenceBadge(small: true),
                      ],
                    ),
                    // Quando e, na mesma linha, o preparo que mudou.
                    Text(
                      [when, ?setup].join(' · '),
                      style: muted.copyWith(fontSize: 13),
                    ),
                    if (isTasted(shot))
                      ShotStars(rating: shot.rating)
                    else
                      // Ainda sem avaliação (#88): o atalho até ela.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 32),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => context.openInApp(
                            Routes.tasteShot(shot.beanId, shot.id),
                          ),
                          child: Text('${l10n.shotTaste} →'),
                        ),
                      ),
                    if (flavors.isNotEmpty) Text(flavors),
                    if (taste.isNotEmpty)
                      Text(taste, style: muted.copyWith(fontSize: 13)),
                    // O comentário inteiro fica no detalhe.
                    if (shot.notes case final notes?)
                      Text(notes, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (showTip ? dialInAdvice(shot, ground: _ground) : null
                        case final advice?) ...[
                      const SizedBox(height: 6),
                      DialInTipBox(advice: advice, shot: shot),
                    ],
                  ],
                ),
              ),
              // O carimbo pequeno no canto (#147).
              if (shotStamp(shot) case final stamp?)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 2),
                  child: stampFor(l10n, stamp, size: 44),
                ),
              ShotMenuButton(shot: shot, data: data, isReference: isReference),
            ],
          ),
        ),
      ),
    );
  }
}

/// A nota em estrelas, ou "sem nota".
class ShotStars extends StatelessWidget {
  const ShotStars({required this.rating, this.size = 16, super.key});

  /// O tamanho de cada estrela: 16 no cartão, maior no detalhe.
  final double size;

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
              size: size,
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
