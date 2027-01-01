import 'package:brewdex/core/platform/native.dart' as native;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uma etapa na Live Activity: aos `at` segundos, o texto `title`.
typedef LiveStep = ({int at, String title});

/// O que a Live Activity mostra (#205): o método, o período ideal (o texto
/// e os segundos), a hora do "Começar", as etapas com a hora e, para cada
/// uma, o "etapa N de M" (#216) e o "aos 4:00" (#229); e os textos dos
/// botões (#223).
typedef LiveBrew = ({
  String method,
  String window,
  DateTime startedAt,
  ({int min, int max}) target,
  List<LiveStep> steps,
  List<String> stepOf,
  List<String> stepAt,
  String restart,
  String stop,
});

/// Um toque num botão da Live Activity (#223): `stop` ou `restart`, e a
/// hora do toque. Devolve se o cronômetro atendeu.
typedef LiveAction = Future<bool> Function(String action, DateTime at);

/// O preparo em andamento como Live Activity, no app do iPhone (#205). O
/// app abre a atividade no "Começar", avisa a etapa da vez enquanto está
/// aberto e a fecha ao parar. No PWA, nada. Nos testes, um falso.
class LiveActivity {
  const LiveActivity({
    this.web = kIsWeb,
    this.nativeStart = native.startLiveActivity,
    this.nativeUpdate = native.updateLiveActivity,
    this.nativeEnd = native.endLiveActivity,
    this.nativeRestart = native.restartLiveActivity,
    this.nativeListen = native.listenLiveActivity,
  });

  final bool web;
  final Future<void> Function(LiveBrew brew) nativeStart;
  final Future<void> Function(int current) nativeUpdate;
  final Future<void> Function() nativeEnd;
  final Future<void> Function(DateTime startedAt) nativeRestart;
  final void Function(LiveAction? onAction) nativeListen;

  Future<void> start(LiveBrew brew) async {
    if (!web) await nativeStart(brew);
  }

  /// A etapa da vez mudou (o índice em `steps`).
  Future<void> update(int current) async {
    if (!web) await nativeUpdate(current);
  }

  Future<void> end() async {
    if (!web) await nativeEnd();
  }

  /// O "Recomeçar" da atividade (#223): a mesma, contando de [startedAt].
  Future<void> restart(DateTime startedAt) async {
    if (!web) await nativeRestart(startedAt);
  }

  /// Quem atende os botões da atividade (#223); `null` para soltar.
  void listen(LiveAction? onAction) {
    if (!web) nativeListen(onAction);
  }
}

final liveActivityProvider = Provider<LiveActivity>(
  (ref) => const LiveActivity(),
);
