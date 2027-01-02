import 'package:brewdex/core/platform/native.dart' as native;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um aviso do cronômetro como notificação: `after` o "Começar", com o
/// título e o texto já escritos; `twice` é o do fim do período ideal (a
/// colher duas vezes).
typedef AlertNotification = ({
  Duration after,
  String title,
  String body,
  bool twice,
});

/// Os avisos do cronômetro como notificações locais (#204). No app do
/// iPhone, eles chegam com o app no fundo ou o iPhone bloqueado, quando o
/// iOS congela o cronômetro; com o app aberto, a notificação não aparece e
/// quem toca é a colher do app. No PWA, nada: o Safari não tem notificação
/// local. Nos testes, um falso.
class AlertNotifications {
  const AlertNotifications({
    this.web = kIsWeb,
    this.nativeSchedule = native.scheduleAlerts,
    this.nativeCancel = native.cancelAlerts,
    this.nativeRemind = native.scheduleReminder,
    this.nativeCancelReminder = native.cancelReminder,
    this.nativeListenTaps = native.listenNotificationTaps,
  });

  final bool web;
  final Future<void> Function(DateTime start, List<AlertNotification> alerts)
  nativeSchedule;
  final Future<void> Function() nativeCancel;
  final Future<void> Function(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String route,
  })
  nativeRemind;
  final Future<void> Function(int id) nativeCancelReminder;
  final Future<void> Function(void Function(String route) onTap)
  nativeListenTaps;

  /// As notificações cobrem os avisos com o app no fundo: um aviso que
  /// passou enquanto o app estava fechado já tocou.
  bool get active => !web;

  /// Agenda [alerts] a partir de [start] (pede a permissão na primeira vez).
  Future<void> schedule(DateTime start, List<AlertNotification> alerts) async {
    if (web || alerts.isEmpty) return;
    await nativeSchedule(start, alerts);
  }

  /// Cancela as que ainda não tocaram.
  Future<void> cancel() async {
    if (web) return;
    await nativeCancel();
  }

  /// O lembrete de avaliar a extração [shotId] (#232): às [at], e o toque
  /// abre [route], a avaliação.
  Future<void> remindTaste(
    String shotId, {
    required DateTime at,
    required String title,
    required String body,
    required String route,
  }) async {
    if (web) return;
    await nativeRemind(
      reminderId(shotId),
      at,
      title: title,
      body: body,
      route: route,
    );
  }

  /// A extração [shotId] foi avaliada: o lembrete não precisa mais chegar.
  Future<void> cancelTaste(String shotId) async {
    if (web) return;
    await nativeCancelReminder(reminderId(shotId));
  }

  /// Quem abre a rota de uma notificação tocada.
  Future<void> listenTaps(void Function(String route) onTap) async {
    if (web) return;
    await nativeListenTaps(onTap);
  }

  /// Um número estável para a extração (FNV-1a, em 30 bits): o
  /// `hashCode` de uma String pode mudar de uma execução para outra.
  static int reminderId(String shotId) {
    var hash = 0x811c9dc5;
    for (final unit in shotId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x3fffffff;
  }
}

final alertNotificationsProvider = Provider<AlertNotifications>(
  (ref) => const AlertNotifications(),
);
