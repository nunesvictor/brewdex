import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:brewdex/features/tasting/presentation/tasting_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A avaliação da extração [shotId] (#88): nota, degustação e comentário,
/// depois de tomar. Tela cheia, por cima da navegação, como o preparo.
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
  const _TastingForm({required this.shot, required this.openedInApp});

  final Shot shot;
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
  late final _notes = TextEditingController(text: _initial.notes);
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  TastingDraft get _draft => TastingDraft(
    rating: _rating,
    notes: _notes.text,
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
    if (saved) _close();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shot = widget.shot;
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionClose,
          icon: const Icon(Icons.close),
          onPressed: _close,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.tastingPageTitle),
            // Qual xícara: a receita e quando.
            Text(
              '${shotRecipeText(l10n, shot)} · '
              '${shotWhen(l10n, shot.createdAt, ref.read(clockProvider)())}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: _save, child: Text(l10n.actionSave)),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RatingField(
                    rating: _rating,
                    onChanged: (rating) => setState(() => _rating = rating),
                  ),
                  gap,
                  TastingSection(
                    levels: _levels,
                    onLevel: (attribute, level) =>
                        setState(() => _levels[attribute] = level),
                    flavors: _flavors,
                    onFlavors: (flavors) => setState(() => _flavors = flavors),
                  ),
                  gap,
                  TextField(
                    controller: _notes,
                    minLines: 3,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.shotNotesLabel,
                      hintText: l10n.shotNotesHint,
                      alignLabelWithHint: true,
                    ),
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

/// A nota de 1 a 5; tocar de novo na escolhida tira a nota.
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
        Text(
          l10n.shotRatingTitle,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 8),
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: l10n.shotRatingLabel(i),
            isSelected: rating == i,
            onPressed: () => onChanged(rating == i ? null : i),
            icon: Icon(
              i <= (rating ?? 0) ? Icons.star : Icons.star_border,
              color: color,
            ),
          ),
      ],
    );
  }
}
