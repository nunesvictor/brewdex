import 'dart:async';

import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:brewdex/features/tasting/domain/balance.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/balance_slider.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:brewdex/features/tasting/presentation/flavor_picker.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// "Como ficou?" (#88, #144): a avaliação da extração [shotId] por toques,
/// depois de tomar. A nota em estrelas, o equilíbrio entre ácido e amargo
/// (com a dica de ajuste ali mesmo), a doçura e o corpo em três palavras e
/// as notas de sabor. O carimbo diz se a extração ficou no alvo. Tela
/// cheia, por cima da navegação, como o preparo.
class ShotTastingPage extends StatelessWidget {
  const ShotTastingPage({
    required this.beanId,
    required this.shotId,
    this.openedInApp = false,
    super.key,
  });

  final String beanId;
  final String shotId;

  /// Aberta de dentro do app: sair volta no histórico (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => BrewDataView(
    builder: (context, data) => switch (shotById(data, shotId)) {
      final shot? when shot.beanId == beanId => _TastingForm(
        shot: shot,
        bean: beanById(data, beanId),
        openedInApp: openedInApp,
      ),
      _ => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.l10n.shotNotFound)),
      ),
    },
  );
}

class _TastingForm extends ConsumerStatefulWidget {
  const _TastingForm({
    required this.shot,
    required this.bean,
    required this.openedInApp,
  });

  final Shot shot;

  /// O grão: as notas do pacote e se é pó (a dica muda, #85).
  final Bean? bean;
  final bool openedInApp;

  @override
  ConsumerState<_TastingForm> createState() => _TastingFormState();
}

class _TastingFormState extends ConsumerState<_TastingForm> {
  late final TastingDraft _initial = TastingDraft.of(widget.shot);
  late int? _rating = _initial.rating;
  late final Map<TasteAttribute, TasteLevel?> _levels = {
    TasteAttribute.acidity: _initial.acidity,
    TasteAttribute.sweetness: _initial.sweetness,
    TasteAttribute.bitterness: _initial.bitterness,
    TasteAttribute.body: _initial.body,
  };
  late List<String> _flavors = _initial.flavors;
  bool _saving = false;

  TastingDraft get _draft => TastingDraft(
    rating: _rating,
    // O comentário é do preparo desde a #142: fica como está.
    notes: _initial.notes,
    flavors: _flavors,
    acidity: _levels[TasteAttribute.acidity],
    sweetness: _levels[TasteAttribute.sweetness],
    bitterness: _levels[TasteAttribute.bitterness],
    body: _levels[TasteAttribute.body],
  );

  /// Fechar ou salvar volta ao grão, sem deixar a tela no histórico (#51).
  void _close() => context.leave(
    ref,
    Routes.bean(widget.shot.beanId),
    openedInApp: widget.openedInApp,
  );

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final saved = await runSave(
      context,
      () => ref.read(shotActionsProvider).taste(widget.shot.id, _draft),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) return;
    // Avaliada: o lembrete (#232), se ainda não chegou, não precisa vir.
    unawaited(ref.read(alertNotificationsProvider).cancelTaste(widget.shot.id));
    _close();
  }

  void _toggleFlavor(String id) => setState(
    () => _flavors = _flavors.contains(id)
        ? [
            for (final f in _flavors)
              if (f != id) f,
          ]
        : [..._flavors, id],
  );

  /// Três palavras para um atributo (doçura, corpo); tocar de novo tira.
  Widget _levelsOf(AppLocalizations l10n, TasteAttribute attribute) =>
      SegmentedButton<TasteLevel>(
        showSelectedIcon: false,
        emptySelectionAllowed: true,
        segments: [
          for (final level in TasteLevel.values)
            ButtonSegment(
              value: level,
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tasteLevelLabel(l10n, attribute, level),
                  maxLines: 1,
                ),
              ),
            ),
        ],
        selected: {?_levels[attribute]},
        onSelectionChanged: (chosen) =>
            setState(() => _levels[attribute] = chosen.firstOrNull),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shot = widget.shot;
    final pack = widget.bean?.packNotes ?? const <String>[];
    // A dica já com o que foi tocado aqui (#78): a mesma regra do cartão.
    final tasted = applyTasting(shot, _draft);
    final advice = dialInAdvice(tasted, ground: widget.bean?.ground ?? false);
    final stamp = shotStamp(shot);
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: MenuLabel(text),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionClose,
          icon: const Icon(Icons.arrow_back),
          onPressed: _close,
        ),
        actions: [
          TextButton(onPressed: _close, child: Text(l10n.tastingLater)),
          const SizedBox(width: 8),
        ],
      ),
      // O botão grande embaixo, como no preparo (#142).
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BigButton(label: l10n.actionSave, onPressed: _save),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            // Qual xícara: quando e a receita.
                            MenuLabel(
                              '${shotWhen(l10n, shot.createdAt, ref.read(clockProvider)())}'
                              ' · ${shotRecipeText(l10n, shot)}',
                            ),
                            Text(
                              l10n.tastingHowWasIt,
                              style: AppFonts.numbers(
                                theme.textTheme.headlineSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (stamp != null) stampFor(l10n, stamp),
                    ],
                  ),
                  title(l10n.shotRatingTitle),
                  _RatingField(
                    rating: _rating,
                    onChanged: (rating) => setState(() => _rating = rating),
                  ),
                  // Com leite ou tônica, o ácido e o amargo não aparecem:
                  // sem equilíbrio e sem dica (#94, #132).
                  if (keepsDialIn(shot.drink)) ...[
                    title(l10n.balanceTitle),
                    BalanceSlider(
                      value: Balance.of(
                        _levels[TasteAttribute.acidity],
                        _levels[TasteAttribute.bitterness],
                      ),
                      onChanged: (balance) => setState(() {
                        _levels[TasteAttribute.acidity] = balance.acidity;
                        _levels[TasteAttribute.bitterness] = balance.bitterness;
                      }),
                    ),
                    if (advice != null) ...[
                      const SizedBox(height: 12),
                      DialInTipBox(advice: advice, shot: tasted),
                    ],
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        l10n.balanceHidden(drinkLabel(l10n, shot.drink!)),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  title(tasteAttributeLabel(l10n, TasteAttribute.sweetness)),
                  _levelsOf(l10n, TasteAttribute.sweetness),
                  title(tasteAttributeLabel(l10n, TasteAttribute.body)),
                  _levelsOf(l10n, TasteAttribute.body),
                  title(l10n.tastingNotesTitle),
                  // As notas do pacote já aparecem para tocar; as outras
                  // vêm da roda.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final flavor in Flavor.fromIds([
                        ...pack,
                        for (final id in _flavors)
                          if (!pack.contains(id)) id,
                      ]))
                        FilterChip(
                          label: Text(flavorLabel(l10n, flavor)),
                          showCheckmark: false,
                          selected: _flavors.contains(flavor.name),
                          onSelected: (_) => _toggleFlavor(flavor.name),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(l10n.flavorWheelOpen),
                        onPressed: () async {
                          final picked = await pickFlavors(
                            context,
                            _flavors,
                            pack: pack,
                          );
                          if (picked != null) {
                            setState(() => _flavors = picked);
                          }
                        },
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

/// A nota de 1 a 5 em estrelas grandes; tocar de novo na escolhida tira a
/// nota.
class _RatingField extends StatelessWidget {
  const _RatingField({required this.rating, required this.onChanged});

  final int? rating;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = AppColors.of(context).highlight;
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: l10n.shotRatingLabel(i),
            isSelected: rating == i,
            iconSize: 36,
            padding: const EdgeInsets.all(2),
            onPressed: () => onChanged(rating == i ? null : i),
            icon: Icon(
              Icons.star,
              color: i <= (rating ?? 0) ? color : color.withValues(alpha: .25),
            ),
          ),
      ],
    );
  }
}
