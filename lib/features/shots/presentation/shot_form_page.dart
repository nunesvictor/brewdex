import 'dart:math';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/dial.dart';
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
import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:brewdex/features/shots/domain/brew_guide.dart';
import 'package:brewdex/features/shots/domain/roast_hint.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/brew_art.dart';
import 'package:brewdex/features/shots/presentation/brew_guide_view.dart';
import 'package:brewdex/features/shots/presentation/drink_fields.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/shots/presentation/roast_hint_box.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/presentation/shot_timer_page.dart';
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

  /// Coado ou prensa: pó e água em gramas, o tempo em m:ss.
  bool get _brewed => _method.brewed;

  bool get _press => _method == BrewMethod.frenchPress;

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
      final seconds? when _brewed => formatMinSec(seconds),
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

  /// A nova é cronometrada (#143): os dials são a receita, e o tempo vem do
  /// cronômetro. Sem cronômetro (e editando), o tempo é digitado.
  late bool _timed = widget.shot == null;

  /// A primeira extração desse método, em qualquer grão (#145): o card do
  /// método vira um convite e o cronômetro mostra as etapas.
  late final bool _firstOfMethod =
      widget.shot == null && isFirstOfMethod(widget.data.shots, _method);

  /// O cronômetro mostra as etapas: na primeira vez do método ou com a
  /// chave do "Como fazer" ligada.
  bool get _guided =>
      _firstOfMethod || ref.read(guidesProvider).contains(_method);

  /// A receita como o cronômetro e o guia a leem. Sem dose ou água ainda
  /// (só no "Como fazer"), vale a receita de partida do método.
  ShotTimerSetup _setup(AppLocalizations l10n) {
    final grind = _grind.text.trim();
    final start = guideRecipe(_method);
    return (
      kicker: '${beanTitle(widget.bean)} · ${_methodTitle(l10n)}',
      method: _method,
      style: _style,
      dose: _number(_Part.dose) ?? start.dose,
      yieldGrams: _number(_Part.yield) ?? start.water,
      grinder: grinderById(widget.data, _grinderId)?.name,
      grindSetting: grind.isEmpty ? null : grind,
      guide: _guided,
    );
  }

  /// Os controladores são `late`: criados no primeiro `build`, quando o
  /// idioma da tela já existe.
  String? _grams(double? grams) => grams == null ? null : _format(grams);

  /// No coado, gramas inteiras costumam bastar: "30", não "30,0".
  String _format(double grams) => _brewed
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
      _notes,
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
    timeSeconds: _brewed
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
    notes: _notes.text,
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

  /// Abre o cronômetro (#143) com a receita; na volta, o tempo e o
  /// rendimento da balança entram e a extração é salva.
  Future<void> _start() async {
    final problems = checkShot(_draft).difference({ShotFieldProblem.time});
    setState(() => _problems = problems);
    if (problems.isNotEmpty) return;
    final setup = _setup(context.l10n);
    final result = await Navigator.of(context).push<ShotTimerResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ShotTimerPage(setup: setup),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _time.text = _brewed ? formatMinSec(result.seconds) : '${result.seconds}';
      if (result.yieldGrams case final grams?) _yield.text = _format(grams);
    });
    await _save(tasteNow: result.tasteNow);
  }

  /// Salva; com [tasteNow] (o "Salvar e avaliar" do cronômetro), abre a
  /// avaliação em vez do aviso.
  Future<void> _save({bool tasteNow = false}) async {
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
    if (tasteNow && created != null) {
      router.go(Routes.tasteShot(widget.bean.id, created!), extra: true);
      return;
    }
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

  double get _doseStep => _brewed ? pourOverDoseStep : gramsStep;
  double get _yieldStep => _brewed ? pourOverWaterStep : gramsStep;

  /// A proporção da receita que veio preenchida (o último coado, a
  /// referência ou a editada): a que a sugestão mantém (#70).
  late final double? _baseRatio = _initial.ratio;

  /// A sugestão do coado (#63, #70); `null` no espresso ou sem o que sugerir.
  PourOverSuggestion? get _suggestion => _brewed
      ? pourOverSuggestion(
          coffee: parseDecimal(_dose.text),
          water: parseDecimal(_yield.text),
          baseRatio: _baseRatio,
          lastEdited: _lastEdited,
          start: startRatio(_method),
        )
      : null;

  /// A dica pela torra (#104): só numa nova de espresso sem extração de
  /// onde partir.
  RoastHint? get _roastHint =>
      widget.shot == null && _source == null && !_brewed
      ? roastHint(widget.data, widget.bean, grinderId: _grinderId)
      : null;

  String? _error(ShotFieldProblem problem, String message) =>
      _problems.contains(problem) ? message : null;

  /// O método no alto do formulário (#141): "Espresso · Normal", "Coado".
  String _methodTitle(AppLocalizations l10n) => _brewed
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
            null => switch (_method) {
              BrewMethod.espresso => l10n.shotPrefilled,
              BrewMethod.pourOver => l10n.pourOverPrefilled,
              BrewMethod.frenchPress => l10n.frenchPressPrefilled,
            }(shotWhen(l10n, source.createdAt, ref.read(clockProvider)())),
          }, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
        ),
      ],
    );
  }

  // ---- A receita com os dials (#142) ----

  TextEditingController _controller(_Part part) => switch (part) {
    _Part.dose => _dose,
    _Part.yield => _yield,
    _Part.time => _time,
    _Part.grind => _grind,
    _Part.temperature => _temperature,
  };

  /// O nome do dial e do campo de digitar.
  String _label(AppLocalizations l10n, _Part part) => switch (part) {
    _Part.dose => _brewed ? l10n.pourOverDoseLabel : l10n.shotDoseLabel,
    _Part.yield => _brewed ? l10n.pourOverWaterLabel : l10n.shotYieldLabel,
    _Part.time => switch (_method) {
      BrewMethod.espresso => l10n.shotTimeLabel,
      BrewMethod.pourOver => l10n.pourOverTimeShort,
      BrewMethod.frenchPress => l10n.frenchPressTimeShort,
    },
    _Part.grind => l10n.shotGrindLabel,
    _Part.temperature => l10n.shotTemperatureShort,
  };

  String _unit(AppLocalizations l10n, _Part part) => switch (part) {
    _Part.dose || _Part.yield => l10n.unitGrams,
    _Part.time => _brewed ? '' : l10n.unitSeconds,
    _Part.grind => switch (grinderById(widget.data, _grinderId)) {
      final grinder? => grinder.name,
      null => '',
    },
    _Part.temperature => '°C',
  };

  /// O passo de um clique do dial.
  double _stepOf(_Part part) => switch (part) {
    _Part.dose => _doseStep,
    _Part.yield => _yieldStep,
    // O coado e a prensa andam de 5 em 5 segundos.
    _Part.time => _brewed ? 5 : 1,
    _Part.grind || _Part.temperature => 1,
  };

  /// O valor do campo como número (o tempo do coado em segundos).
  double? _number(_Part part) {
    final text = _controller(part).text;
    return switch (part) {
      _Part.time when _brewed => parseMinSec(text)?.toDouble(),
      _ => parseDecimal(text),
    };
  }

  /// O texto de [value] no formato do campo.
  String _text(_Part part, double value) => switch (part) {
    _Part.dose || _Part.yield => _format(value),
    _Part.time when _brewed => formatMinSec(value.round()),
    _Part.grind => formatGramsShort(context.l10n, value),
    _ => '${value.round()}',
  };

  /// Um clique do dial: [delta] passos. Vazio, o primeiro clique parte de
  /// um valor que faz sentido (o tempo de referência, 93 °C).
  void _step(_Part part, int delta) {
    switch (part) {
      case _Part.dose || _Part.yield:
        _stepGrams(_controller(part), delta * _stepOf(part));
      case _Part.time when !_brewed:
        _stepSeconds(delta);
      case _:
        final start = switch (part) {
          _Part.time =>
            _timeReference?.toDouble() ??
                brewTargetSeconds(_method).min.toDouble(),
          _Part.temperature => 93.0,
          _ => 0.0,
        };
        final current = _number(part) ?? start;
        final next = current + delta * _stepOf(part);
        setState(
          () => _controller(part).text = _text(part, next < 0 ? 0 : next),
        );
    }
  }

  /// O valor depois de [delta] passos, para o leitor de tela.
  String? _neighbor(_Part part, int delta) => switch (_number(part)) {
    final value? => _text(part, max(0, value + delta * _stepOf(part))),
    null => null,
  };

  /// O valor da receita de onde veio, quando mudou (o "era 13"). O tempo
  /// é resultado e não vem preenchido: não tem "era".
  String? _was(_Part part) {
    if (_source == null) return null;
    final before = switch (part) {
      _Part.dose => _initial.doseGrams,
      _Part.yield => _initial.yieldGrams,
      _Part.grind => parseDecimal(_initial.grindSetting ?? ''),
      _Part.temperature => _initial.temperatureC?.toDouble(),
      _Part.time => null,
    };
    if (part == _Part.grind) {
      final was = _initial.grindSetting?.trim() ?? '';
      return was.isEmpty || was == _grind.text.trim() ? null : was;
    }
    if (before == null || before == _number(part)) return null;
    return _text(part, before);
  }

  /// O número de voltas do risco: um clique é um passo de 15°.
  double _turns(_Part part) => (_number(part) ?? 0) / _stepOf(part) / 24;

  /// O anel de números do ajuste grande, com o de agora no meio.
  List<String>? _ring(_Part part) {
    final value = _number(part);
    if (value == null) return null;
    final step = _stepOf(part);
    return [
      for (var i = -3; i <= 3; i++)
        if (value + i * step < 0) '' else _text(part, value + i * step),
    ];
  }

  ShotFieldProblem? _problemOf(_Part part) => switch (part) {
    _Part.dose => ShotFieldProblem.dose,
    _Part.yield => ShotFieldProblem.yield,
    _Part.time => ShotFieldProblem.time,
    _Part.temperature => ShotFieldProblem.temperature,
    _Part.grind => null,
  };

  bool _hasError(_Part part) => _problems.contains(_problemOf(part));

  /// A mensagem de cada erro, embaixo dos dials.
  List<String> _errors(AppLocalizations l10n) => [
    for (final problem in _problems)
      switch (problem) {
        ShotFieldProblem.dose =>
          _brewed ? l10n.pourOverDoseError : l10n.shotDoseError,
        ShotFieldProblem.yield =>
          _brewed ? l10n.pourOverWaterError : l10n.shotYieldError,
        ShotFieldProblem.time => switch (_method) {
          BrewMethod.espresso => l10n.shotTimeError,
          BrewMethod.pourOver => l10n.pourOverTimeError,
          BrewMethod.frenchPress => l10n.frenchPressTimeError,
        },
        ShotFieldProblem.temperature => l10n.shotTemperatureError(
          minTemperatureC,
          maxTemperatureC,
        ),
        // O leite e a água têm o erro no próprio campo, em "Mais detalhes".
        ShotFieldProblem.milk || ShotFieldProblem.water => null,
      },
  ].nonNulls.toList();

  /// Os dials embaixo da receita: o que mais muda. Cronometrada, a dose, o
  /// rendimento e a moagem; digitada, o tempo entra no lugar da dose, que
  /// fica no cartão (tocar na linha abre o dial).
  List<_Part> get _dials => [
    if (_ground || _timed) _Part.dose,
    _Part.yield,
    if (!_timed) _Part.time,
    if (!_ground) _Part.grind,
  ];

  Widget _dial(
    AppLocalizations l10n,
    _Part part, {
    double size = 96,
    bool showLabel = true,
  }) {
    final was = _was(part);
    final hint = part == _Part.time && _time.text.trim().isEmpty
        ? switch (_timeReference) {
            final s? when !_brewed && _startsFromReference =>
              l10n.shotTimeReference(s),
            final s? when !_brewed => l10n.shotTimeLast(s),
            _ => null,
          }
        : null;
    return Dial(
      label: _label(l10n, part),
      value: _controller(part).text.trim(),
      turns: _turns(part),
      size: size,
      showLabel: showLabel,
      changed: was != null,
      error: _hasError(part),
      footer: hint ?? (was == null ? _unit(l10n, part) : l10n.shotDialWas(was)),
      increasedValue: _neighbor(part, 1),
      decreasedValue: _neighbor(part, -1),
      onStep:
          part == _Part.grind &&
              _number(part) == null &&
              _grind.text.trim().isNotEmpty
          ? null
          : (delta) => _step(part, delta),
      onTap: () => _openDial(part),
    );
  }

  /// O ajuste grande (#142): o dial com o anel de números, como o do
  /// moedor, e o campo para digitar.
  Future<void> _openDial(_Part part) async {
    final l10n = context.l10n;
    final grinders = grindersByName(widget.data);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void changed() {
            setSheet(() {});
            setState(() {});
          }

          final theme = Theme.of(context);
          final was = _was(part);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Center(
                    child: MenuLabel(switch (_unit(l10n, part)) {
                      final grinder
                          when part == _Part.grind && grinder.isNotEmpty =>
                        '${_label(l10n, part)} · $grinder',
                      _ => _label(l10n, part),
                    }),
                  ),
                  // A moagem é de um moedor: escolher aqui, se houver mais
                  // de um; sem nenhum, o caminho para cadastrar.
                  if (part == _Part.grind)
                    if (grinders.isEmpty)
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          this.context.go(Routes.grinders);
                        },
                        child: Text(l10n.shotNoGrinder),
                      )
                    else if (grinders.length > 1)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          for (final g in grinders)
                            ChoiceChip(
                              label: Text(g.name),
                              selected: _grinderId == g.id,
                              onSelected: (on) {
                                _grinderId = on ? g.id : null;
                                changed();
                              },
                            ),
                        ],
                      ),
                  Center(
                    child: Dial(
                      label: _label(l10n, part),
                      value: _controller(part).text.trim(),
                      turns: _turns(part),
                      size: 240,
                      showLabel: false,
                      ring: _ring(part),
                      increasedValue: _neighbor(part, 1),
                      decreasedValue: _neighbor(part, -1),
                      footer: was == null ? null : l10n.shotDialWas(was),
                      onStep:
                          part == _Part.grind &&
                              _number(part) == null &&
                              _grind.text.trim().isNotEmpty
                          ? null
                          : (delta) {
                              _step(part, delta);
                              changed();
                            },
                    ),
                  ),
                  Text(
                    l10n.shotDialHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (part == _Part.grind && _brewed)
                    Text(
                      _press
                          ? l10n.frenchPressGrindHint
                          : l10n.pourOverGrindHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  TextField(
                    controller: _controller(part),
                    textAlign: TextAlign.center,
                    keyboardType: switch (part) {
                      _Part.time when _brewed => TextInputType.datetime,
                      _Part.time || _Part.temperature => TextInputType.number,
                      _Part.grind => TextInputType.text,
                      _ => const TextInputType.numberWithOptions(decimal: true),
                    },
                    inputFormatters: switch (part) {
                      _Part.dose || _Part.yield => [
                        FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                      ],
                      _Part.time when _brewed => [
                        FilteringTextInputFormatter.allow(RegExp('[0-9:]')),
                      ],
                      _Part.time || _Part.temperature => [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      _Part.grind => null,
                    },
                    onChanged: (_) {
                      if (part == _Part.dose || part == _Part.yield) {
                        _edited(_controller(part));
                      }
                      changed();
                    },
                    decoration: InputDecoration(
                      labelText: _label(l10n, part),
                      hintText: part == _Part.time && _brewed ? 'm:ss' : null,
                      suffixText: part == _Part.grind
                          ? null
                          : _unit(l10n, part),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted) setState(() {});
  }

  /// Uma linha do cartão da receita: tocar abre o dial grande.
  Widget _row(AppLocalizations l10n, _Part part, {String? extra}) => RecipeRow(
    label: _label(l10n, part),
    value: _controller(part).text.trim(),
    detail: [_unit(l10n, part), ?extra].where((s) => s.isNotEmpty).join(' · '),
    changed: _was(part) != null,
    error: _hasError(part),
    onTap: () => _openDial(part),
  );

  // ---- "Mais detalhes" (#142) ----

  bool _moreOpen = false;
  late final _notes = TextEditingController(text: _initial.notes);

  /// O resumo de "Mais detalhes", fechado: o que vale, ou o que tem lá.
  String _moreSummary(AppLocalizations l10n) {
    final parts = [
      if (!_brewed) ...[
        if (_basketSize case final size?) basketSizeLabel(l10n, size),
        if (_basketWall case final wall?) basketWallShort(l10n, wall),
      ],
      if (_temperature.text.trim().isNotEmpty) '${_temperature.text.trim()} °C',
      if (!_brewed && _drink != null) drinkLabel(l10n, _drink!),
    ];
    if (parts.isNotEmpty) return parts.join(' · ');
    return _brewed ? l10n.pourOverMoreDetailsHint : l10n.shotMoreDetailsHint;
  }

  Widget _option({
    required BrewArt art,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    String? hint,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? colors.highlightContainer
              : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? colors.highlight : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Column(
                spacing: 2,
                children: [
                  BrewArtView(art),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge,
                  ),
                  if (hint != null)
                    Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  _DrinkGroup get _drinkGroup => switch (_drink) {
    null => _DrinkGroup.pure,
    Drink.espressoTonic => _DrinkGroup.tonic,
    final d when isWaterDrink(d) => _DrinkGroup.water,
    _ => _DrinkGroup.milk,
  };

  void _pickGroup(_DrinkGroup group) => setState(() {
    if (group == _drinkGroup) return;
    _drink = switch (group) {
      _DrinkGroup.pure => null,
      _DrinkGroup.water => Drink.americano,
      _DrinkGroup.milk => Drink.cappuccino,
      _DrinkGroup.tonic => Drink.espressoTonic,
    };
  });

  Widget _moreDetails(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _moreOpen = !_moreOpen),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Icon(_moreOpen ? Icons.remove : Icons.add),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.shotMoreDetails,
                          style: theme.textTheme.titleSmall,
                        ),
                        if (!_moreOpen) Text(_moreSummary(l10n), style: muted),
                      ],
                    ),
                  ),
                  Icon(_moreOpen ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (_moreOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  // O filtro do porta-filtro é só do espresso (#63), como ele
                  // é: a cesta rasa ou funda e o fundo da cesta. Tocar de novo
                  // na escolhida tira a escolha (#33).
                  if (!_brewed) ...[
                    MenuLabel(l10n.shotBasketTitle),
                    Row(
                      spacing: 8,
                      children: [
                        for (final size in BasketSize.values)
                          _option(
                            art: basketArt(size),
                            label: basketSizeLabel(l10n, size),
                            hint: switch (size) {
                              BasketSize.oneCup => l10n.basketOneCupHint,
                              BasketSize.twoCups => l10n.basketTwoCupsHint,
                            },
                            selected: _basketSize == size,
                            onTap: () => setState(
                              () => _basketSize = _basketSize == size
                                  ? null
                                  : size,
                            ),
                          ),
                      ],
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        for (final wall in BasketWall.values)
                          _option(
                            art: wallArt(wall),
                            label: basketWallLabel(l10n, wall),
                            hint: switch (wall) {
                              BasketWall.singleWall =>
                                l10n.basketSingleWallHint,
                              BasketWall.doubleWall =>
                                l10n.basketDoubleWallHint,
                            },
                            selected: _basketWall == wall,
                            onTap: () => setState(
                              () => _basketWall = _basketWall == wall
                                  ? null
                                  : wall,
                            ),
                          ),
                      ],
                    ),
                    Text(l10n.shotBasketHint, style: muted),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MenuLabel(l10n.shotTemperatureShort),
                            Text(l10n.shotTemperatureHint, style: muted),
                          ],
                        ),
                      ),
                      _dial(
                        l10n,
                        _Part.temperature,
                        size: 76,
                        showLabel: false,
                      ),
                    ],
                  ),
                  // A bebida é só do espresso (#94), cada uma no seu copo.
                  if (!_brewed) ...[
                    MenuLabel(l10n.shotDrinkLabel),
                    Row(
                      spacing: 6,
                      children: [
                        for (final group in _DrinkGroup.values)
                          _option(
                            art: switch (group) {
                              _DrinkGroup.pure => BrewArt.drinkPure,
                              _DrinkGroup.water => BrewArt.drinkWater,
                              _DrinkGroup.milk => BrewArt.drinkMilk,
                              _DrinkGroup.tonic => BrewArt.drinkTonic,
                            },
                            label: switch (group) {
                              _DrinkGroup.pure => l10n.drinkGroupPure,
                              _DrinkGroup.water => l10n.drinkGroupWaterShort,
                              _DrinkGroup.milk => l10n.drinkGroupMilkShort,
                              _DrinkGroup.tonic => l10n.drinkGroupTonic,
                            },
                            selected: _drinkGroup == group,
                            onTap: () => _pickGroup(group),
                          ),
                      ],
                    ),
                    if (_drink != null)
                      DrinkFields(
                        drink: _drink,
                        choices: [
                          for (final d in Drink.values)
                            if (switch (_drinkGroup) {
                              _DrinkGroup.water =>
                                isWaterDrink(d) && d != Drink.espressoTonic,
                              _DrinkGroup.tonic => d == Drink.espressoTonic,
                              _ => !isWaterDrink(d),
                            })
                              d,
                        ],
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
                  TextField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.shotNotesLabel,
                      hintText: l10n.shotNotesFormHint,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = _draft.ratio;
    const gap = SizedBox(height: 14);
    final source = _source;
    final errors = _errors(l10n);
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
            Text(switch ((_method, widget.shot == null)) {
              (BrewMethod.espresso, true) => l10n.shotNew,
              (BrewMethod.espresso, false) => l10n.shotEditTitle,
              (BrewMethod.pourOver, true) => l10n.pourOverNew,
              (BrewMethod.pourOver, false) => l10n.pourOverEditTitle,
              (BrewMethod.frenchPress, true) => l10n.frenchPressNew,
              (BrewMethod.frenchPress, false) => l10n.frenchPressEditTitle,
            }),
            Text(
              beanTitle(widget.bean),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      // O botão grande embaixo, ao alcance do polegar (#142).
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_timed)
                    BigButton(
                      label: switch (_method) {
                        _ when _firstOfMethod => l10n.guideStartWith,
                        BrewMethod.espresso => l10n.shotStart,
                        BrewMethod.pourOver => l10n.pourOverStart,
                        BrewMethod.frenchPress => l10n.frenchPressStart,
                      },
                      icon: Icons.play_arrow,
                      onPressed: _start,
                    )
                  else
                    BigButton(label: l10n.actionSave, onPressed: _save),
                  if (widget.shot == null)
                    TextButton(
                      onPressed: () => setState(() {
                        _timed = !_timed;
                        _problems = const {};
                      }),
                      child: Text(
                        _timed ? l10n.shotSaveUntimed : l10n.shotTimeInstead,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                      color: _startsFromReference || _firstOfMethod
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
                                if (_firstOfMethod) ...[
                                  Text(
                                    switch (_method) {
                                      BrewMethod.espresso =>
                                        l10n.guideFirstEspresso,
                                      BrewMethod.pourOver =>
                                        l10n.guideFirstPourOver,
                                      BrewMethod.frenchPress =>
                                        l10n.guideFirstFrenchPress,
                                    },
                                    style: AppFonts.numbers(
                                      theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  Text(
                                    l10n.guideFirstHint,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                                if (source != null) _sourceLine(l10n, source),
                                // Nas outras vezes, o guia fica à mão.
                                if (!_firstOfMethod && widget.shot == null)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      icon: const Icon(
                                        Icons.menu_book_outlined,
                                        size: 18,
                                      ),
                                      label: Text(l10n.guideHowTo),
                                      onPressed: () =>
                                          showHowTo(context, _setup(l10n)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CoffeeArtView(methodArt(_method), width: 72),
                        ],
                      ),
                    ),
                  ),
                  // A dica de ajuste da extração de onde esta partiu (#78).
                  if (source != null)
                    if (dialInAdvice(source, ground: widget.bean.ground)
                        case final advice?) ...[
                      const SizedBox(height: 8),
                      DialInTipBox(advice: advice, shot: source),
                    ],
                  gap,
                  // O estilo no topo da receita do espresso (#131), com o
                  // alvo dele embaixo.
                  if (!_brewed) ...[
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
                    const SizedBox(height: 6),
                    Text(
                      l10n.shotTargets(
                        formatSecondsRange(espressoTargetSeconds(_style)),
                        formatRatioRange(l10n, espressoTargetRatio(_style)),
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    gap,
                  ],
                  MenuLabel(l10n.shotRecipeTitle),
                  const SizedBox(height: 6),
                  // A receita como num cardápio: tocar numa linha abre o
                  // dial grande daquele valor.
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          _row(l10n, _Part.dose),
                          _row(
                            l10n,
                            _Part.yield,
                            extra: ratio == null
                                ? null
                                : formatRatio(l10n, ratio),
                          ),
                          if (_timed)
                            // O tempo-alvo só informa: quem mede é o
                            // cronômetro (#143).
                            RecipeRow(
                              label: l10n.shotTargetTime,
                              value: _brewed
                                  ? '${formatMinSec(brewTargetSeconds(_method).min)}'
                                        '–${formatMinSec(brewTargetSeconds(_method).max)}'
                                  : formatSecondsRange(
                                      espressoTargetSeconds(_style),
                                    ),
                              detail: _brewed ? '' : 's',
                            )
                          else
                            _row(l10n, _Part.time),
                          if (!_ground) _row(l10n, _Part.grind),
                        ],
                      ),
                    ),
                  ),
                  gap,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final part in _dials)
                        Flexible(child: _dial(l10n, part)),
                    ],
                  ),
                  for (final error in errors)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
                  if (_suggestion case final suggestion?) ...[
                    const SizedBox(height: 12),
                    _PourOverSuggestionCard(
                      press: _press,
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
                  gap,
                  _moreDetails(l10n),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Os valores da receita que têm dial (#142).
enum _Part { dose, yield, time, grind, temperature }

/// Os copos da bebida (#142): só o espresso, com água, com leite, tônica.
enum _DrinkGroup { pure, water, milk, tonic }

/// A sugestão do coado e da prensa (#63, #70, #138): o ponto de partida
/// (1:16 no coado, 1:15 na prensa) ou a proporção de antes, com o botão
/// para usar.
class _PourOverSuggestionCard extends StatelessWidget {
  const _PourOverSuggestionCard({
    required this.suggestion,
    required this.grams,
    required this.onUse,
    required this.press,
  });

  final PourOverSuggestion suggestion;

  /// Na prensa, o ponto de partida é outro.
  final bool press;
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
                (PourOverField.water, null) =>
                  press
                      ? l10n.frenchPressSuggestion(grams)
                      : l10n.pourOverSuggestion(grams),
                (PourOverField.coffee, null) =>
                  press
                      ? l10n.frenchPressSuggestionCoffee(grams)
                      : l10n.pourOverSuggestionCoffee(grams),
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
            // A explicação do ponto de partida, só nele.
            if (suggestion.keptRatio == null)
              Text(
                press
                    ? l10n.frenchPressSuggestionHint
                    : l10n.pourOverSuggestionHint,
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
