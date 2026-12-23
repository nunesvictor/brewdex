import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:brewdex/features/milks/presentation/milks_page.dart';
import 'package:brewdex/features/shots/domain/roast_hint.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/drink_fields.dart';
import 'package:brewdex/features/shots/presentation/roast_hint_box.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/shots_providers.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Nova extração do grão [beanId] ou, com [shotId], editar uma. Tela
/// cheia, por cima da navegação.
class ShotFormPage extends StatelessWidget {
  const ShotFormPage({
    required this.beanId,
    super.key,
    this.shotId,
    this.fromShotId,
    this.method,
    this.openedInApp = false,
  });

  final String beanId;
  final String? shotId;

  /// Numa nova, a extração de onde copiar a receita (o Repetir da
  /// referência); sem ela, a última do grão.
  final String? fromShotId;

  /// Numa nova, o método escolhido (#63); sem ele, o espresso. Editando ou
  /// no Repetir, vale o da extração.
  final BrewMethod? method;

  /// Aberta de dentro do app: sair volta no histórico (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => BrewDataView(
    builder: (context, data) {
      final bean = beanById(data, beanId);
      final shot = shotId == null ? null : shotById(data, shotId!);
      if (bean == null || (shotId != null && shot == null)) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text(context.l10n.shotNotFound)),
        );
      }
      return _ShotForm(
        data: data,
        bean: bean,
        shot: shot,
        fromShotId: fromShotId,
        method: method,
        openedInApp: openedInApp,
      );
    },
  );
}

class _ShotForm extends ConsumerStatefulWidget {
  const _ShotForm({
    required this.data,
    required this.bean,
    this.shot,
    this.fromShotId,
    this.method,
    this.openedInApp = false,
  });

  final BrewData data;
  final Bean bean;
  final String? fromShotId;
  final BrewMethod? method;
  final bool openedInApp;

  /// A extração sendo editada; `null` numa nova.
  final Shot? shot;

  @override
  ConsumerState<_ShotForm> createState() => _ShotFormState();
}

class _ShotFormState extends ConsumerState<_ShotForm> {
  /// A extração de onde a nova copiou a receita: a pedida (o Repetir), se
  /// for deste grão; senão, a última do grão; na primeira do grão no método,
  /// a do pacote anterior (#106). `null` editando, ou sem nenhuma delas.
  late final Shot? _source = widget.shot == null
      ? _requestedSource ??
            latestShot(widget.data, widget.bean.id, _method) ??
            previousPackSource(widget.data, widget.bean, _method)
      : null;

  /// A receita veio de uma referência: a do Repetir, ou a do pacote anterior
  /// (#106). O aviso ganha a estrela.
  bool get _startsFromReference =>
      _fromReference ||
      switch ((_sourcePack, _source)) {
        (final pack?, final source?) =>
          pack.references[source.method] == source.id,
        _ => false,
      };

  /// O pacote anterior, quando a receita veio dele (#106).
  Bean? get _sourcePack => switch (_source) {
    final source? when source.beanId != widget.bean.id => beanById(
      widget.data,
      source.beanId,
    ),
    _ => null,
  };

  /// Espresso ou coado (#63): o da extração editada, o do Repetir, ou o
  /// escolhido em "Nova extração".
  late final BrewMethod _method =
      widget.shot?.method ??
      _requestedSource?.method ??
      widget.method ??
      BrewMethod.espresso;

  bool get _pourOver => _method == BrewMethod.pourOver;

  Shot? get _requestedSource => switch (widget.fromShotId) {
    final id? => switch (shotById(widget.data, id)) {
      final shot? when shot.beanId == widget.bean.id => shot,
      _ => null,
    },
    null => null,
  };

  /// A nova veio do Repetir da referência.
  bool get _fromReference =>
      widget.fromShotId != null &&
      _source?.id == widget.fromShotId &&
      _source?.id == widget.bean.references[_source?.method];

  late final ShotDraft _initial = switch ((widget.shot, _source)) {
    (final shot?, _) => ShotDraft.of(shot),
    (null, final source?) => ShotDraft.prefilledFrom(source),
    (null, null) => ShotDraft(
      method: _method,
      // Pó de pacote: sem moedor, em qualquer método (#63, #85).
      grinderId: widget.bean.ground ? null : defaultGrinderId(widget.data),
    ),
  };

  late final _dose = TextEditingController(text: _grams(_initial.doseGrams));
  late final _yield = TextEditingController(text: _grams(_initial.yieldGrams));
  late final _time = TextEditingController(
    text: switch (_initial.timeSeconds) {
      final seconds? when _pourOver => formatMinSec(seconds),
      final seconds => seconds?.toString(),
    },
  );
  late final _grind = TextEditingController(text: _initial.grindSetting);
  late final _temperature = TextEditingController(
    text: _initial.temperatureC?.toString(),
  );

  /// Com um moedor só, é sempre ele (o campo nem aparece).
  late String? _grinderId = switch (widget.data.grinders) {
    _ when _ground => null,
    [final only] => only.id,
    _ => _initial.grinderId,
  };

  /// Pó de pacote: o formulário não pede moedor nem regulagem, no coado e
  /// no espresso (#85).
  bool get _ground => widget.bean.ground;
  late BasketSize? _basketSize = _initial.basketSize;

  late BasketWall? _basketWall = _initial.basketWall;

  /// O estilo do espresso (#131): o da extração de onde veio, ou o normal.
  late EspressoStyle _style = _initial.style;

  /// A bebida com leite (#94), só no espresso.
  late Drink? _drink = _initial.drink;
  late final _milkAmount = TextEditingController(
    text: switch (_initial.milkAmount) {
      final amount? => formatGramsShort(context.l10n, amount),
      null => null,
    },
  );

  /// A água da bebida com água (#132).
  late final _water = TextEditingController(text: _initial.waterMl?.toString());

  /// A da extração de onde veio; sem ela, a da última bebida com leite.
  late MilkUnit _milkUnit = _initial.milkUnit ?? defaultMilkUnit(widget.data);

  /// Um leite apagado vira "sem leite cadastrado".
  late String? _milkId = milkById(widget.data, _initial.milkId)?.id;
  late Foam? _foam = _initial.foam;
  int _milkPicks = 0;

  /// Os erros aparecem só depois da primeira tentativa de salvar.
  Set<ShotFieldProblem> _problems = const {};
  bool _saving = false;

  /// Os controladores são `late`: criados no primeiro `build`, quando o
  /// idioma da tela já existe.
  String? _grams(double? grams) => grams == null ? null : _format(grams);

  /// No coado, gramas inteiras costumam bastar: "30", não "30,0".
  String _format(double grams) => _pourOver
      ? formatGramsShort(context.l10n, grams)
      : formatGrams(context.l10n, grams);

  @override
  void dispose() {
    for (final c in [
      _dose,
      _yield,
      _time,
      _grind,
      _temperature,
      _milkAmount,
      _water,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  ShotDraft get _draft => ShotDraft(
    method: _method,
    doseGrams: parseDecimal(_dose.text),
    yieldGrams: parseDecimal(_yield.text),
    // No coado, m:ss e opcional (#63).
    timeSeconds: _pourOver
        ? parseMinSec(_time.text)
        : int.tryParse(_time.text.trim()),
    grinderId: _grinderId,
    grindSetting: _ground ? null : _grind.text,
    temperatureC: int.tryParse(_temperature.text.trim()),
    basketSize: _basketSize,
    basketWall: _basketWall,
    drink: _drink,
    milkId: _milkId,
    milkAmount: parseDecimal(_milkAmount.text),
    milkUnit: _milkUnit,
    foam: _foam,
    style: _style,
    waterMl: int.tryParse(_water.text.trim()),
  );

  /// "Novo leite…" (#94): cadastra sem sair do formulário e já escolhe.
  Future<void> _newMilk() async {
    setState(() => _milkPicks++);
    final id = await createMilk(context, ref);
    if (id != null && mounted) {
      setState(() {
        _milkId = id;
        _milkPicks++;
      });
    }
  }

  /// Fechar ou salvar volta ao grão, sem deixar o formulário no histórico
  /// (#51).
  void _close() => context.leave(
    ref,
    Routes.bean(widget.bean.id),
    openedInApp: widget.openedInApp,
  );

  Future<void> _save() async {
    final draft = _draft;
    final problems = checkShot(draft);
    setState(() => _problems = problems);
    if (problems.isNotEmpty || _saving) return;
    setState(() => _saving = true);
    final actions = ref.read(shotActionsProvider);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    String? created;
    final saved = await runSave(context, () async {
      switch (widget.shot) {
        case final shot?:
          await actions.update(shot.id, draft);
        case null:
          created = await actions.create(widget.bean.id, draft);
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) return;
    _close();
    // A avaliação vem depois de tomar (#88): o aviso lembra e leva até ela.
    if (created case final id?) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.shotSavedTasteLater),
          persist: false,
          action: SnackBarAction(
            label: l10n.shotTaste,
            onPressed: () =>
                router.go(Routes.tasteShot(widget.bean.id, id), extra: true),
          ),
        ),
      );
    }
  }

  /// Soma [delta] gramas ao campo (vazio conta como zero; nunca abaixo de 0).
  void _stepGrams(TextEditingController field, double delta) {
    final next = roundGrams((parseDecimal(field.text) ?? 0) + delta);
    setState(() {
      field.text = _format(next < 0 ? 0 : next);
      _edited(field);
    });
  }

  /// O campo do coado mexido por último (#70): a sugestão segue ele.
  PourOverField? _lastEdited;

  void _edited(TextEditingController field) => _lastEdited =
      identical(field, _dose) ? PourOverField.coffee : PourOverField.water;

  /// O tempo da extração de onde veio a receita (a referência ou a
  /// última): a dica do campo Tempo, que vem vazio (#28).
  int? get _timeReference => _source?.timeSeconds;

  /// Com o campo vazio, o primeiro toque parte do tempo de referência.
  void _stepSeconds(int delta) {
    final current = int.tryParse(_time.text.trim()) ?? _timeReference ?? 0;
    final next = current + delta;
    setState(() => _time.text = '${next < 0 ? 0 : next}');
  }

  double get _doseStep => _pourOver ? pourOverDoseStep : gramsStep;
  double get _yieldStep => _pourOver ? pourOverWaterStep : gramsStep;

  /// A proporção da receita que veio preenchida (o último coado, a
  /// referência ou a editada): a que a sugestão mantém (#70).
  late final double? _baseRatio = _initial.ratio;

  /// A sugestão do coado (#63, #70); `null` no espresso ou sem o que sugerir.
  PourOverSuggestion? get _suggestion => _pourOver
      ? pourOverSuggestion(
          coffee: parseDecimal(_dose.text),
          water: parseDecimal(_yield.text),
          baseRatio: _baseRatio,
          lastEdited: _lastEdited,
        )
      : null;

  /// A dica pela torra (#104): só numa nova de espresso sem extração de
  /// onde partir.
  RoastHint? get _roastHint =>
      widget.shot == null && _source == null && !_pourOver
      ? roastHint(widget.data, widget.bean, grinderId: _grinderId)
      : null;

  String? _error(ShotFieldProblem problem, String message) =>
      _problems.contains(problem) ? message : null;

  /// O método no alto do formulário (#141): "Espresso · Normal", "Coado".
  String _methodTitle(AppLocalizations l10n) => _pourOver
      ? methodLabel(l10n, _method)
      : '${methodLabel(l10n, _method)} · ${styleLabel(l10n, _style)}';

  /// De onde veio a receita: a última extração, a referência ou o pacote
  /// anterior.
  Widget _sourceLine(AppLocalizations l10n, Shot source) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          _startsFromReference ? Icons.star : Icons.history,
          size: 18,
          color: _startsFromReference
              ? AppColors.of(context).highlight
              : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(switch (_sourcePack) {
            final pack? =>
              (_startsFromReference
                  ? l10n.shotPrefilledPreviousPack
                  : l10n.shotPrefilledPreviousPackLatest)(
                formatDayMonth(l10n, packOpenedOn(pack)),
              ),
            null when _fromReference => l10n.shotPrefilledReference,
            null => (_pourOver ? l10n.pourOverPrefilled : l10n.shotPrefilled)(
              shotWhen(l10n, source.createdAt, ref.read(clockProvider)()),
            ),
          }, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final grinders = grindersByName(widget.data);
    final ratio = _draft.ratio;
    const gap = SizedBox(height: 16);
    final grams = l10n.unitGrams;
    final source = _source;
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
            Text(switch ((_pourOver, widget.shot == null)) {
              (false, true) => l10n.shotNew,
              (false, false) => l10n.shotEditTitle,
              (true, true) => l10n.pourOverNew,
              (true, false) => l10n.pourOverEditTitle,
            }),
            Text(
              beanTitle(widget.bean),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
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
                  // O primeiro espresso do grão: a dica pela torra (#104).
                  if (_roastHint case final hint?) ...[
                    RoastHintBox(
                      bean: widget.bean,
                      hint: hint,
                      grinder: grinderById(widget.data, _grinderId)?.name ?? '',
                    ),
                    gap,
                  ],
                  // O método no alto, com a ilustração (#141); embaixo, de
                  // onde veio a receita.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _startsFromReference
                          ? AppColors.of(context).highlightContainer
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 4,
                              children: [
                                MenuLabel(_methodTitle(l10n)),
                                if (source != null) _sourceLine(l10n, source),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CoffeeArtView(methodArt(_method), width: 72),
                        ],
                      ),
                    ),
                  ),
                  gap,
                  if (source != null) ...[
                    // A dica de dial-in da extração de onde esta partiu (#78).
                    if (dialInAdvice(source, ground: widget.bean.ground)
                        case final advice?) ...[
                      const SizedBox(height: 8),
                      DialInTipBox(advice: advice, shot: source),
                    ],
                    gap,
                  ],
                  // O estilo no topo da receita do espresso (#131).
                  if (!_pourOver) ...[
                    Text(
                      l10n.shotStyleLabel,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      label: l10n.shotStyleLabel,
                      container: true,
                      child: SegmentedButton<EspressoStyle>(
                        segments: [
                          for (final style in EspressoStyle.values)
                            ButtonSegment(
                              value: style,
                              label: Text(styleLabel(l10n, style)),
                            ),
                        ],
                        selected: {_style},
                        showSelectedIcon: false,
                        onSelectionChanged: (chosen) =>
                            setState(() => _style = chosen.single),
                      ),
                    ),
                    gap,
                  ],
                  _StepperField(
                    controller: _dose,
                    label: _pourOver
                        ? l10n.pourOverDoseLabel
                        : l10n.shotDoseLabel,
                    unit: grams,
                    decimal: true,
                    minusLabel: _pourOver
                        ? l10n.pourOverDoseLess
                        : l10n.shotDoseLess,
                    plusLabel: _pourOver
                        ? l10n.pourOverDoseMore
                        : l10n.shotDoseMore,
                    onMinus: () => _stepGrams(_dose, -_doseStep),
                    onPlus: () => _stepGrams(_dose, _doseStep),
                    onChanged: () => setState(() => _edited(_dose)),
                    errorText: _error(
                      ShotFieldProblem.dose,
                      _pourOver ? l10n.pourOverDoseError : l10n.shotDoseError,
                    ),
                  ),
                  gap,
                  _StepperField(
                    controller: _yield,
                    label: _pourOver
                        ? l10n.pourOverWaterLabel
                        : l10n.shotYieldLabel,
                    unit: grams,
                    decimal: true,
                    minusLabel: _pourOver
                        ? l10n.pourOverWaterLess
                        : l10n.shotYieldLess,
                    plusLabel: _pourOver
                        ? l10n.pourOverWaterMore
                        : l10n.shotYieldMore,
                    onMinus: () => _stepGrams(_yield, -_yieldStep),
                    onPlus: () => _stepGrams(_yield, _yieldStep),
                    onChanged: () => setState(() => _edited(_yield)),
                    errorText: _error(
                      ShotFieldProblem.yield,
                      _pourOver ? l10n.pourOverWaterError : l10n.shotYieldError,
                    ),
                  ),
                  if (_suggestion case final suggestion?) ...[
                    const SizedBox(height: 12),
                    _PourOverSuggestionCard(
                      suggestion: suggestion,
                      grams: _format(suggestion.grams),
                      onUse: () => setState(
                        () =>
                            (suggestion.field == PourOverField.coffee
                                    ? _dose
                                    : _yield)
                                .text = _format(
                              suggestion.grams,
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: Text.rich(
                          TextSpan(
                            text: '${l10n.shotRatioLabel}  ',
                            children: [
                              TextSpan(
                                text: ratio == null
                                    ? '—'
                                    : formatRatio(l10n, ratio),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSecondaryContainer,
                                ),
                              ),
                              // O alvo do estilo, ao lado (#131).
                              if (!_pourOver)
                                TextSpan(
                                  text:
                                      '  ·  ${l10n.shotRatioTarget(formatRatioRange(l10n, espressoTargetRatio(_style)))}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSecondaryContainer,
                                  ),
                                ),
                            ],
                          ),
                          style: TextStyle(color: scheme.onSecondaryContainer),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_pourOver)
                    TextField(
                      controller: _time,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: l10n.pourOverTimeLabel,
                        hintText: 'm:ss',
                        helperText: l10n.pourOverTimeHelper,
                        errorText: _error(
                          ShotFieldProblem.time,
                          l10n.pourOverTimeError,
                        ),
                      ),
                    )
                  else
                    _StepperField(
                      controller: _time,
                      label: l10n.shotTimeLabel,
                      unit: l10n.unitSeconds,
                      decimal: false,
                      minusLabel: l10n.shotTimeLess,
                      plusLabel: l10n.shotTimeMore,
                      onMinus: () => _stepSeconds(-1),
                      onPlus: () => _stepSeconds(1),
                      onChanged: () {},
                      helperText: switch (_timeReference) {
                        final seconds? when _startsFromReference =>
                          l10n.shotTimeReference(seconds),
                        final seconds? => l10n.shotTimeLast(seconds),
                        null => null,
                      },
                      errorText: _error(
                        ShotFieldProblem.time,
                        l10n.shotTimeError,
                      ),
                    ),
                  gap,
                  if (_ground)
                    const SizedBox.shrink()
                  else if (grinders.isEmpty) ...[
                    TextField(
                      controller: _grind,
                      decoration: InputDecoration(
                        labelText: l10n.shotGrindLabel,
                        hintText: l10n.shotGrindHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => context.go(Routes.grinders),
                        child: Text(l10n.shotNoGrinder),
                      ),
                    ),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Com um moedor só, ele já vem escolhido: sem lista.
                        if (grinders.length > 1) ...[
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<String?>(
                              initialValue: _grinderId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.shotGrinderLabel,
                              ),
                              items: [
                                DropdownMenuItem(
                                  child: Text(l10n.shotGrinderNone),
                                ),
                                for (final g in grinders)
                                  DropdownMenuItem(
                                    value: g.id,
                                    child: Text(
                                      g.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (id) =>
                                  setState(() => _grinderId = id),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _grind,
                            decoration: InputDecoration(
                              labelText: grinders.length == 1
                                  ? l10n.shotGrindOn(grinders.single.name)
                                  : l10n.shotGrindLabel,
                              hintText: l10n.shotGrindHint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (_pourOver && !_ground) ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.pourOverGrindHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  // O filtro do porta-filtro é só do espresso (#63).
                  if (!_pourOver) ...[
                    // Sem moedor, o filtro vem logo depois do tempo.
                    if (!_ground) gap,
                    _BasketField(
                      size: _basketSize,
                      wall: _basketWall,
                      onSize: (size) => setState(() => _basketSize = size),
                      onWall: (wall) => setState(() => _basketWall = wall),
                    ),
                  ],
                  if (!_ground || !_pourOver) gap,
                  TextField(
                    controller: _temperature,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.shotTemperatureLabel,
                      suffixText: '°C',
                      errorText: _error(
                        ShotFieldProblem.temperature,
                        l10n.shotTemperatureError(
                          minTemperatureC,
                          maxTemperatureC,
                        ),
                      ),
                    ),
                  ),
                  // A bebida com leite é só do espresso (#94).
                  if (!_pourOver) ...[
                    gap,
                    DrinkFields(
                      drink: _drink,
                      amount: _milkAmount,
                      unit: _milkUnit,
                      milkId: _milkId,
                      foam: _foam,
                      milks: milksByName(widget.data),
                      milkPicks: _milkPicks,
                      amountError: _error(
                        ShotFieldProblem.milk,
                        l10n.shotMilkError,
                      ),
                      onDrink: (drink) => setState(() => _drink = drink),
                      onUnit: (unit) => setState(() => _milkUnit = unit),
                      onMilk: (id) => setState(() => _milkId = id),
                      onNewMilk: _newMilk,
                      onFoam: (foam) => setState(() => _foam = foam),
                      water: _water,
                      waterError: _error(
                        ShotFieldProblem.water,
                        l10n.shotWaterError,
                      ),
                    ),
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

/// Um número com botões −/+ dos lados (área de toque de 48 px).
class _StepperField extends StatelessWidget {
  const _StepperField({
    required this.controller,
    required this.label,
    required this.unit,
    required this.decimal,
    required this.minusLabel,
    required this.plusLabel,
    required this.onMinus,
    required this.onPlus,
    required this.onChanged,
    required this.errorText,
    this.helperText,
  });

  final TextEditingController controller;
  final String label;
  final String unit;

  /// Aceita vírgula ou ponto (gramas); senão, só inteiros (segundos).
  final bool decimal;
  final String minusLabel;
  final String plusLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onChanged;
  final String? errorText;

  /// Uma dica embaixo do campo (o tempo de referência).
  final String? helperText;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      IconButton.outlined(
        tooltip: minusLabel,
        onPressed: onMinus,
        icon: const Icon(Icons.remove),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextField(
          controller: controller,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              decimal ? RegExp('[0-9.,]') : RegExp('[0-9]'),
            ),
          ],
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: label,
            suffixText: unit,
            // O número vai na serifa (#140); a unidade, no texto normal.
            suffixStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            errorText: errorText,
            helperText: helperText,
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.outlined(
        tooltip: plusLabel,
        onPressed: onPlus,
        icon: const Icon(Icons.add),
      ),
    ],
  );
}

/// O filtro (#33): tamanho e parede, cada um opcional. Tocar de novo na
/// opção escolhida tira a escolha (`emptySelectionAllowed`).
class _BasketField extends StatelessWidget {
  const _BasketField({
    required this.size,
    required this.wall,
    required this.onSize,
    required this.onWall,
  });

  final BasketSize? size;
  final BasketWall? wall;
  final ValueChanged<BasketSize?> onSize;
  final ValueChanged<BasketWall?> onWall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.shotBasketTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Semantics(
          label: l10n.shotBasketSizeLabel,
          container: true,
          child: SegmentedButton<BasketSize>(
            segments: [
              for (final s in BasketSize.values)
                ButtonSegment(value: s, label: Text(basketSizeLabel(l10n, s))),
            ],
            selected: {?size},
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            onSelectionChanged: (chosen) => onSize(chosen.firstOrNull),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: l10n.shotBasketWallLabel,
          container: true,
          child: SegmentedButton<BasketWall>(
            segments: [
              for (final w in BasketWall.values)
                ButtonSegment(value: w, label: Text(basketWallLabel(l10n, w))),
            ],
            selected: {?wall},
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            onSelectionChanged: (chosen) => onWall(chosen.firstOrNull),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.shotBasketHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// O ponto de partida do coado: a água sugerida, com o botão para usar.
/// A sugestão do coado (#63, #70): o ponto de partida (1:16) ou a
/// proporção de antes, com o botão para usar.
class _PourOverSuggestionCard extends StatelessWidget {
  const _PourOverSuggestionCard({
    required this.suggestion,
    required this.grams,
    required this.onUse,
  });

  final PourOverSuggestion suggestion;
  final String grams;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.highlightContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              switch ((suggestion.field, suggestion.keptRatio)) {
                (PourOverField.water, null) => l10n.pourOverSuggestion(grams),
                (PourOverField.coffee, null) => l10n.pourOverSuggestionCoffee(
                  grams,
                ),
                (PourOverField.water, final ratio?) => l10n.pourOverKeepWater(
                  formatRatio(l10n, ratio),
                  grams,
                ),
                (PourOverField.coffee, final ratio?) => l10n.pourOverKeepCoffee(
                  formatRatio(l10n, ratio),
                  grams,
                ),
              },
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: colors.onHighlightContainer,
              ),
            ),
            // A explicação do 1:16, só no ponto de partida.
            if (suggestion.keptRatio == null)
              Text(
                l10n.pourOverSuggestionHint,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onHighlightContainer,
                ),
              ),
            FilledButton(
              onPressed: onUse,
              child: Text(l10n.pourOverUseSuggestion(grams)),
            ),
          ],
        ),
      ),
    );
  }
}
