import 'dart:async';

import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/chime.dart';
import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/live_activity.dart';
import 'package:brewdex/core/platform/screen.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/features/shots/domain/brew_guide.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/brew_guide_view.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/shots/presentation/timer_art.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A receita que o cronômetro lembra (#143).
typedef ShotTimerSetup = ({
  /// Em cima: "Japy · Espresso · Normal".
  String kicker,
  BrewMethod method,
  EspressoStyle style,
  double dose,

  /// O rendimento-alvo (espresso) ou a água (coado).
  double yieldGrams,
  String? grinder,
  String? grindSetting,

  /// Com o guia do método (#145): as etapas na hora certa.
  bool guide,
});

/// O que o cronômetro devolve: o tempo, o rendimento da balança (no
/// espresso) e se a avaliação vem agora.
/// O `saved`, quando vem, é completado pelo formulário depois de salvar:
/// o "Parar" da Live Activity (#232) espera por ele.
typedef ShotTimerResult = ({
  int seconds,
  double? yieldGrams,
  bool tasteNow,
  Completer<void>? saved,
});

/// O cronômetro de tela cheia (#143), para usar com a mão ocupada. Abre
/// parado; "Começar" conta, "Parar" grava o tempo e pergunta quanto saiu.
///
/// O tempo é a diferença entre o relógio de agora e o do começo, e não uma
/// soma de tiques: se o app for para o fundo, ele continua certo. Enquanto
/// conta, a tela fica acesa.
class ShotTimerPage extends ConsumerStatefulWidget {
  const ShotTimerPage({required this.setup, super.key});

  final ShotTimerSetup setup;

  @override
  ConsumerState<ShotTimerPage> createState() => _ShotTimerPageState();
}

class _ShotTimerPageState extends ConsumerState<ShotTimerPage> {
  DateTime? _startedAt;
  DateTime? _stoppedAt;
  Timer? _ticker;

  /// O guia (#145): as etapas e as de antes marcadas como feitas.
  late final List<TimedStep> _steps = brewGuide(
    widget.setup.method,
    target: _target,
  );
  final Set<int> _done = {};

  /// Os avisos (#198) e o próximo a tocar.
  late final List<TimerAlert> _alerts = timerAlerts(
    widget.setup.method,
    target: _target,
    guide: widget.setup.guide,
  );
  int _nextAlert = 0;

  /// Os avisos como notificações (#204), lidos no começo: o `ref` não vale
  /// mais no `dispose`, que as cancela.
  late final AlertNotifications _notifications;

  /// A Live Activity do preparo (#205), lida no começo como as notificações.
  late final LiveActivity _live;

  /// A etapa da vez que a Live Activity mostra; `null` sem atividade.
  int? _liveStep;

  @override
  void initState() {
    super.initState();
    _notifications = ref.read(alertNotificationsProvider);
    _live = ref.read(liveActivityProvider)..listen(_onLiveAction);
  }

  /// A segunda colher do aviso duplo, depois que a primeira termina.
  Timer? _echo;
  static const _echoDelay = Duration(milliseconds: 1200);

  /// Coado ou prensa: o tempo em m:ss, sem perguntar o rendimento.
  bool get _brewed => widget.setup.method.brewed;

  bool get _press => widget.setup.method == BrewMethod.frenchPress;

  ({int min, int max}) get _target =>
      targetSeconds(widget.setup.method, widget.setup.style);

  /// Uma volta do anel: um pouco mais que o fim do alvo.
  double get _lap => _target.max * 1.06;

  DateTime _now() => ref.read(clockProvider)();

  int get _seconds => switch ((_startedAt, _stoppedAt)) {
    (final start?, final stop?) => stop.difference(start).inSeconds,
    (final start?, null) => _now().difference(start).inSeconds,
    _ => 0,
  };

  bool get _running => _startedAt != null && _stoppedAt == null;

  void _start() {
    setState(() {
      _startedAt = _now();
      _stoppedAt = null;
    });
    _nextAlert = 0;
    _startTicker();
    screenKeeper()(on: true);
    // Dentro do toque em "Começar": o iPhone só libera o som assim (#189).
    if (_alerts.isNotEmpty) {
      unawaited(ref.read(chimeProvider).prepare());
      unawaited(_notifications.schedule(_startedAt!, _alertTexts()));
    }
    if (_brewed) {
      _liveStep = 0;
      unawaited(_live.start(_liveBrew()));
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  /// Um toque nos botões da Live Activity (#223), com o app no fundo. O
  /// iOS espera a resposta: só responde depois de mexer na atividade e nos
  /// avisos. Um toque de antes deste preparo não vale.
  Future<bool> _onLiveAction(String action, DateTime at) async {
    final start = _startedAt;
    if (!mounted || !_running || start == null || at.isBefore(start)) {
      return false;
    }
    switch (action) {
      case 'stop':
        // Salva direto, como o "Salvar e provar depois" (#232): com o app
        // no fundo, uma folha aberta se perderia se o iOS fechasse o app.
        await _stopAt(at);
        if (!mounted) return true;
        final saved = Completer<void>();
        Navigator.of(context).pop<ShotTimerResult>((
          seconds: _seconds,
          yieldGrams: _brewed ? null : widget.setup.yieldGrams,
          tasteNow: false,
          saved: saved,
        ));
        await saved.future.timeout(_saveWait, onTimeout: () {});
      case 'restart':
        await _relaunch(at);
      default:
        return false;
    }
    return true;
  }

  /// Quanto o "Parar" da Live Activity espera o formulário salvar.
  static const _saveWait = Duration(seconds: 5);

  /// O "Recomeçar" da Live Activity (#223): diferente do da tela, já volta
  /// a contar, na mesma atividade (sem ela, a atividade sumiria).
  Future<void> _relaunch(DateTime at) async {
    _echo?.cancel();
    setState(() {
      _startedAt = at;
      _stoppedAt = null;
    });
    _nextAlert = 0;
    _startTicker();
    _liveStep = 0;
    await Future.wait([
      _live.restart(at),
      if (_alerts.isNotEmpty)
        _notifications.cancel().then(
          (_) => _notifications.schedule(at, _alertTexts()),
        ),
    ]);
  }

  /// As etapas com hora (as do cronômetro), para a Live Activity.
  late final List<({GuideStep step, int at})> _timedSteps = [
    for (final (:step, :at) in _steps)
      if (at != null) (step: step, at: at),
  ];

  /// O que a Live Activity mostra (#205): os mesmos textos da etapa atual
  /// (#209).
  LiveBrew _liveBrew() {
    final l10n = context.l10n;
    final setup = widget.setup;
    final target = _target;
    return (
      method: methodLabel(l10n, setup.method),
      window: l10n.liveActivityWindow(
        '${formatMinSec(target.min)}–${formatMinSec(target.max)}',
      ),
      startedAt: _startedAt!,
      target: target,
      steps: [
        for (final (:step, :at) in _timedSteps)
          (at: at, title: guideTitle(l10n, step, setup)),
      ],
      stepOf: [
        for (var i = 1; i <= _timedSteps.length; i++)
          l10n.liveActivityStepOf(i, _timedSteps.length),
      ],
      stepAt: [
        for (final (step: _, :at) in _timedSteps)
          l10n.liveActivityAt(formatMinSec(at)),
      ],
      restart: l10n.timerRestart,
      stop: l10n.timerStop,
    );
  }

  /// Um aviso com mais que isso de atraso passou com o app no fundo.
  static const _late = 2;

  /// O texto de cada aviso, para a notificação (#204): o método e a hora no
  /// título; no texto, a etapa do guia daquela hora ou, sem etapa, o
  /// começo ou o fim do período ideal.
  List<AlertNotification> _alertTexts() {
    final l10n = context.l10n;
    final setup = widget.setup;
    final method = methodLabel(l10n, setup.method);
    return [
      for (final (:at, :times) in _alerts)
        (
          after: Duration(seconds: at),
          title: '$method · ${formatMinSec(at)}',
          body: switch (_steps.where((s) => s.at == at).firstOrNull) {
            _ when times > 1 => l10n.alertWindowEnd,
            (:final step, at: _)? => guideTitle(l10n, step, setup),
            null => l10n.alertWindowStart,
          },
          twice: times > 1,
        ),
    ];
  }

  /// Um tique: redesenha e toca o aviso que chegou (#189, #198): a colher
  /// na caneca e uma vibração leve (o iPhone ignora a vibração). Se o app
  /// voltar do fundo depois de vários avisos, toca só o último.
  void _tick() {
    setState(() {});
    final live = _liveStep;
    if (live != null) {
      final now = _timedSteps.lastIndexWhere((s) => s.at <= _seconds);
      if (now != live) unawaited(_live.update(_liveStep = now));
    }
    var times = 0;
    while (_nextAlert < _alerts.length && _alerts[_nextAlert].at <= _seconds) {
      final alert = _alerts[_nextAlert++];
      // Passou com o app no fundo: a notificação já tocou (#204).
      if (_notifications.active && alert.at < _seconds - _late) continue;
      times = alert.times;
    }
    if (times == 0) return;
    final chime = ref.read(chimeProvider)..play();
    unawaited(HapticFeedback.mediumImpact());
    _echo?.cancel();
    if (times > 1) _echo = Timer(_echoDelay, chime.play);
  }

  /// Para o relógio, os avisos e a atividade; termina quando os dois
  /// últimos terminarem.
  Future<void> _halt() {
    _ticker?.cancel();
    _ticker = null;
    _echo?.cancel();
    final live = _liveStep != null;
    _liveStep = null;
    screenKeeper()(on: false);
    return Future.wait([_notifications.cancel(), if (live) _live.end()]);
  }

  void _restart() {
    unawaited(_halt());
    setState(() {
      _startedAt = null;
      _stoppedAt = null;
    });
  }

  Future<void> _stop() async {
    unawaited(_stopAt(_now()));
    await _finish();
  }

  /// Para a contagem em [at] (o toque, na tela ou na Live Activity).
  Future<void> _stopAt(DateTime at) {
    final halted = _halt();
    setState(() => _stoppedAt = at);
    return halted;
  }

  /// A folha do fim: quanto saiu (espresso) e salvar.
  Future<void> _finish() async {
    final seconds = _seconds;
    final setup = widget.setup;
    var grams = setup.yieldGrams;
    final tasteNow = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      // A régua do rendimento corre com o dedo: arrastar não fecha a folha.
      enableDrag: _brewed,
      showDragHandle: _brewed,
      builder: (context) => StatefulBuilder(
        builder: (context, changed) => _brewed
            ? _PourOverDone(setup: setup, seconds: seconds)
            : _YieldSheet(
                setup: setup,
                seconds: seconds,
                grams: grams,
                onStep: (delta) => changed(() {
                  final next = roundGrams(grams + delta * gramsStep);
                  grams = next < 0 ? 0 : next;
                }),
              ),
      ),
    );
    if (!mounted || tasteNow == null) return;
    Navigator.of(context).pop<ShotTimerResult>((
      seconds: seconds,
      yieldGrams: _brewed ? null : grams,
      tasteNow: tasteNow,
      saved: null,
    ));
  }

  /// O guia (#145). Parado, as etapas de antes (tocar marca como feita) e
  /// a primeira com hora, a do "Começar"; contando, a etapa da vez em
  /// destaque e a próxima numa linha.
  Widget _guide(AppLocalizations l10n) {
    final setup = widget.setup;
    final now = currentGuideStep(_steps, _seconds);
    if (_startedAt == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        children: [
          Center(child: MenuLabel(l10n.guideBefore)),
          const SizedBox(height: 8),
          for (final (i, s) in _steps.indexed)
            if (i <= now)
              GuideStepTile(
                number: i + 1,
                title: guideTitle(l10n, s.step, setup),
                hint: guideHint(l10n, s.step, setup),
                mark: switch (i) {
                  _ when _done.contains(i) => GuideMark.done,
                  _ when i == now => GuideMark.now,
                  _ => GuideMark.todo,
                },
                onTap: i == now
                    ? null
                    : () => setState(
                        () =>
                            _done.contains(i) ? _done.remove(i) : _done.add(i),
                      ),
              ),
        ],
      );
    }
    final step = _steps[now].step;
    final next = now + 1 < _steps.length ? _steps[now + 1] : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      children: [
        GuideNowCard(
          kicker: l10n.guideNow(now + 1, _steps.length),
          title: guideTitle(l10n, step, setup),
          hint: guideHint(l10n, step, setup),
        ),
        if (next case (:final step, at: final at?)) ...[
          const SizedBox(height: 10),
          Text(
            l10n.guideNext(
              _brewed ? formatMinSec(at) : '$at s',
              guideTitle(l10n, step, setup),
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _live.listen(null);
    unawaited(_halt());
    super.dispose();
  }

  /// Sem o guia, no coado e na prensa em andamento (#209): o que fazer
  /// agora, em destaque, e a próxima etapa com a hora. Na última, até quando
  /// vai o período ideal; depois dele, só o aviso de que passou.
  Widget _stepNow(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final setup = widget.setup;
    final seconds = _seconds;
    final past = seconds >= _target.max;
    final now = currentGuideStep(_steps, seconds);
    final next = now + 1 < _steps.length ? _steps[now + 1] : null;
    final hint = switch (next) {
      _ when past => null,
      (:final step, :final at?) =>
        '${formatMinSec(at)} · ${guideTitle(l10n, step, setup)}',
      _ => l10n.timerWindowUntil(formatMinSec(_target.max)),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        spacing: 4,
        children: [
          Text(
            past
                ? l10n.alertWindowEnd
                : guideTitle(l10n, _steps[now].step, setup),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: past ? scheme.error : scheme.onSurface,
            ),
          ),
          if (hint != null)
            Text(
              hint,
              textAlign: TextAlign.center,
              style: AppFonts.numbers(theme.textTheme.bodyLarge)?.copyWith(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
                color: scheme.onSurfaceVariant,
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
    final setup = widget.setup;
    final seconds = _seconds;
    final target = _target;
    final grams = formatGramsShort(l10n, setup.dose);
    final hint = switch ((_brewed, _startedAt == null)) {
      (true, _) =>
        (_press ? l10n.timerFrenchPressHint : l10n.timerPourOverHint)(
          grams,
          formatGramsShort(l10n, setup.yieldGrams),
        ),
      (false, true) => l10n.timerReadyHint(
        [
          l10n.timerBasket(grams),
          if ((setup.grinder, setup.grindSetting) case (
            final grinder?,
            final setting?,
          ))
            l10n.timerGrind(grinder, setting),
        ].join(', '),
      ),
      (false, false) => l10n.timerRunningHint(
        formatGramsShort(l10n, setup.yieldGrams),
      ),
    };
    final status = switch ((_startedAt, _stoppedAt)) {
      (null, _) => l10n.timerReady,
      (_, null) => switch (setup.method) {
        BrewMethod.espresso => l10n.timerRunning,
        BrewMethod.pourOver => l10n.timerPourOverRunning,
        BrewMethod.frenchPress => l10n.timerFrenchPressRunning,
      },
      _ => l10n.timerStopped,
    };
    // O guia só enquanto não parou: parado, vem a folha do fim.
    final guide = setup.guide && _stoppedAt == null;
    final range = _brewed
        ? '${formatMinSec(target.min)}–${formatMinSec(target.max)}'
        : formatSecondsRange(target);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: l10n.actionClose,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(child: Center(child: MenuLabel(setup.kicker))),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MenuLabel(status),
                  const SizedBox(height: 12),
                  TimerArt(
                    // Até 300, e sem passar de 40% da altura (telas baixas).
                    // Com o guia, menor, para as etapas caberem.
                    size: [
                      MediaQuery.sizeOf(context).width - 48,
                      MediaQuery.sizeOf(context).height * (guide ? .26 : .4),
                      if (guide) 220.0 else 300.0,
                    ].reduce((a, b) => a < b ? a : b),
                    method: setup.method,
                    progress: seconds / _lap,
                    target: (start: target.min / _lap, end: target.max / _lap),
                    fill: _startedAt == null ? 0 : (seconds + 1) / target.min,
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: _running,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: _brewed ? formatMinSec(seconds) : '$seconds',
                            style: AppFonts.numbers(
                              theme.textTheme.displayLarge,
                            )?.copyWith(fontSize: 80, height: 1),
                          ),
                          TextSpan(
                            text: _brewed
                                ? ' · ${l10n.timerTarget(range)}'
                                : ' s · ${l10n.timerTarget(range)}',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (guide)
                    Expanded(child: _guide(l10n))
                  else if (_brewed && _running) ...[
                    _stepNow(l10n),
                    const Spacer(),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        hint,
                        textAlign: TextAlign.center,
                        style: AppFonts.numbers(theme.textTheme.bodyLarge)
                            ?.copyWith(
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w400,
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    const Spacer(),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _startedAt == null
                        ? BigButton(
                            label: l10n.timerStart,
                            icon: Icons.play_arrow,
                            onPressed: _start,
                          )
                        : Row(
                            spacing: 12,
                            children: [
                              Expanded(
                                flex: 2,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(58),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: _restart,
                                  child: Text(l10n.timerRestart),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: _running
                                    ? BigButton(
                                        label: l10n.timerStop,
                                        onPressed: _stop,
                                      )
                                    : BigButton(
                                        label: l10n.actionSave,
                                        onPressed: _finish,
                                      ),
                              ),
                            ],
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
}

/// Os dois botões do fim: salvar e avaliar agora, ou depois.
class _SaveButtons extends StatelessWidget {
  const _SaveButtons();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BigButton(
          label: l10n.timerSaveAndTaste,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.timerSaveTasteLater),
        ),
      ],
    );
  }
}

/// "Quanto saiu?" (#143): o rendimento na régua (v1.0.1), com a proporção
/// ao vivo e o carimbo do estilo.
class _YieldSheet extends StatelessWidget {
  const _YieldSheet({
    required this.setup,
    required this.seconds,
    required this.grams,
    required this.onStep,
  });

  final ShotTimerSetup setup;
  final int seconds;
  final double grams;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final ratio = grams / setup.dose;
    final stamp = espressoStamp(
      seconds: seconds,
      ratio: ratio,
      style: setup.style,
    );
    final value = formatGrams(l10n, grams);
    final target = espressoTargetRatio(setup.style);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                      MenuLabel(
                        l10n.timerYieldKicker(
                          '$seconds',
                          formatGramsShort(l10n, setup.dose),
                        ),
                      ),
                      Text(
                        l10n.timerYieldTitle,
                        style: AppFonts.numbers(theme.textTheme.titleLarge),
                      ),
                    ],
                  ),
                ),
                stampFor(l10n, stamp),
              ],
            ),
            const SizedBox(height: 12),
            // A régua (v1.0.1) no lugar do giro: o número entre o − e o +,
            // a proporção ao vivo e a faixa do estilo em dourado.
            Row(
              children: [
                StepButton(
                  icon: Icons.remove,
                  tooltip: l10n.stepLess,
                  onStep: () => onStep(-1),
                ),
                Expanded(
                  child: Column(
                    spacing: 2,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: value),
                            TextSpan(
                              text: ' g',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        style: AppFonts.numbers(
                          TextStyle(
                            fontSize: 44,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '${formatRatio(l10n, ratio)} · '
                        '${l10n.timerTarget(formatRatioRange(l10n, target))}',
                        style: muted,
                      ),
                    ],
                  ),
                ),
                StepButton(
                  icon: Icons.add,
                  tooltip: l10n.stepMore,
                  onStep: () => onStep(1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            NumberRuler(
              label: l10n.shotYieldLabel,
              value: grams,
              step: gramsStep,
              format: (grams) => formatGrams(l10n, grams),
              band: (
                min: setup.dose * target.min,
                max: setup.dose * target.max,
              ),
              onStep: onStep,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.timerYieldHint,
              style: muted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const _SaveButtons(),
          ],
        ),
      ),
    );
  }
}

/// O fim do coado (#143) e da prensa (#138): o tempo fica gravado; a água
/// já está na receita.
class _PourOverDone extends StatelessWidget {
  const _PourOverDone({required this.setup, required this.seconds});

  final ShotTimerSetup setup;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            MenuLabel(
              l10n.timerPourOverKicker(
                formatMinSec(seconds),
                formatGramsShort(l10n, setup.dose),
                formatGramsShort(l10n, setup.yieldGrams),
              ),
            ),
            Text(
              setup.method == BrewMethod.frenchPress
                  ? l10n.timerFrenchPressDone
                  : l10n.timerPourOverDone,
              style: AppFonts.numbers(theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 16),
            const _SaveButtons(),
          ],
        ),
      ),
    );
  }
}
