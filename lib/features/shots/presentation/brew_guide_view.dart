import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:brewdex/features/shots/domain/brew_guide.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/presentation/shot_timer_page.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// O título de uma etapa do guia (#145), com os valores da receita.
String guideTitle(AppLocalizations l10n, GuideStep step, ShotTimerSetup r) {
  final dose = formatGramsShort(l10n, r.dose);
  final water = formatGramsShort(l10n, r.yieldGrams);
  return switch (step) {
    GuideStep.heatWater => l10n.guideHeatWater,
    GuideStep.heatMachine => l10n.guideHeatMachine,
    GuideStep.rinseFilter => l10n.guideRinseFilter,
    GuideStep.grind => l10n.guideGrind(dose),
    GuideStep.tamp => l10n.guideTamp,
    GuideStep.startPump => l10n.guideStartPump,
    GuideStep.watchScale => l10n.guideWatchScale,
    // A floração: o dobro do pó em água.
    GuideStep.bloom => l10n.guideBloom(formatGramsShort(l10n, r.dose * 2)),
    GuideStep.pourCircles => l10n.guidePourCircles(water),
    GuideStep.drain => l10n.guideDrain,
    GuideStep.pourAll => l10n.guidePourAll(water),
    GuideStep.stir => l10n.guideStir,
    GuideStep.steep => l10n.guideSteep(
      formatMinSec(targetSeconds(r.method, r.style).min),
    ),
    GuideStep.plunge => l10n.guidePlunge,
  };
}

/// A explicação de uma etapa, embaixo do título.
String guideHint(AppLocalizations l10n, GuideStep step, ShotTimerSetup r) {
  final target = targetSeconds(r.method, r.style);
  return switch (step) {
    GuideStep.heatWater => l10n.guideHeatWaterHint,
    GuideStep.heatMachine => l10n.guideHeatMachineHint,
    GuideStep.rinseFilter => l10n.guideRinseFilterHint,
    GuideStep.grind => [
      switch (r.method) {
        BrewMethod.espresso => l10n.guideGrindFine,
        BrewMethod.pourOver => l10n.guideGrindMedium,
        BrewMethod.frenchPress => l10n.guideGrindCoarse,
      },
      if ((r.grinder, r.grindSetting) case (final grinder?, final setting?))
        l10n.guideGrindOn(grinder, setting),
    ].join(' '),
    GuideStep.tamp => l10n.guideTampHint,
    GuideStep.startPump => l10n.guideStartPumpHint,
    GuideStep.watchScale => l10n.guideWatchScaleHint(
      formatGramsShort(l10n, r.yieldGrams),
      target.max,
    ),
    GuideStep.bloom => l10n.guideBloomHint,
    GuideStep.pourCircles => l10n.guidePourCirclesHint,
    GuideStep.drain => l10n.guideDrainHint(
      '${formatMinSec(target.min)}–${formatMinSec(target.max)}',
    ),
    GuideStep.pourAll => l10n.guidePourAllHint,
    GuideStep.stir => l10n.guideStirHint,
    GuideStep.steep => l10n.guideSteepHint,
    GuideStep.plunge => l10n.guidePlungeHint,
  };
}

/// Como uma etapa aparece: feita (riscada), a da vez (em destaque) ou
/// ainda por vir.
enum GuideMark { done, now, todo }

/// Uma etapa numerada: o número num círculo, o título e a explicação.
/// Com [onTap], tocar marca ou desmarca como feita.
class GuideStepTile extends StatelessWidget {
  const GuideStepTile({
    required this.number,
    required this.title,
    required this.hint,
    this.mark = GuideMark.todo,
    this.onTap,
    super.key,
  });

  final int number;
  final String title;
  final String hint;
  final GuideMark mark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = AppColors.of(context).label;
    final done = mark == GuideMark.done;
    final (fill, ink, border) = switch (mark) {
      GuideMark.done => (label, scheme.surface, label),
      GuideMark.now => (scheme.primary, scheme.onPrimary, scheme.primary),
      GuideMark.todo => (Colors.transparent, label, label),
    };
    return Semantics(
      label: done ? l10n.guideStepDone(title) : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: border, width: 1.5),
                ),
                child: done
                    ? Icon(Icons.check, size: 16, color: ink)
                    : Text(
                        '$number',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: done ? scheme.onSurfaceVariant : null,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A etapa da vez, em destaque no cronômetro: grande para ler de longe.
class GuideNowCard extends StatelessWidget {
  const GuideNowCard({
    required this.kicker,
    required this.title,
    required this.hint,
    super.key,
  });

  final String kicker;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.highlightContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              MenuLabel(kicker),
              Text(
                title,
                style: AppFonts.numbers(theme.textTheme.titleLarge)
                    ?.copyWith(color: colors.onHighlightContainer),
              ),
              Text(
                hint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onHighlightContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Como fazer" (#145): as etapas do método numa folha, para rever quando
/// quiser, e a chave que liga as etapas no cronômetro.
Future<void> showHowTo(BuildContext context, ShotTimerSetup recipe) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HowTo(recipe: recipe),
    );

class _HowTo extends ConsumerWidget {
  const _HowTo({required this.recipe});

  final ShotTimerSetup recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final method = recipe.method;
    final steps = brewGuide(
      method,
      target: targetSeconds(method, recipe.style),
    );
    final on = ref.watch(guidesProvider).contains(method);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        MenuLabel(l10n.guideHowTo),
                        Text(
                          methodLabel(l10n, method),
                          style: AppFonts.numbers(theme.textTheme.titleLarge),
                        ),
                      ],
                    ),
                  ),
                  CoffeeArtView(methodArt(method), width: 64),
                ],
              ),
              for (final (i, s) in steps.indexed)
                GuideStepTile(
                  number: i + 1,
                  title: guideTitle(l10n, s.step, recipe),
                  hint: guideHint(l10n, s.step, recipe),
                ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.guideShowInTimer),
                value: on,
                onChanged: (value) =>
                    ref.read(guidesProvider.notifier).set(method, on: value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
