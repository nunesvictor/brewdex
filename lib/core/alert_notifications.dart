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
  });

  final bool web;
  final Future<void> Function(DateTime start, List<AlertNotification> alerts)
  nativeSchedule;
  final Future<void> Function() nativeCancel;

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
}

final alertNotificationsProvider = Provider<AlertNotifications>(
  (ref) => const AlertNotifications(),
);
