import 'package:brewdex/core/alert_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/helpers.dart';

void main() {
  final start = DateTime.utc(2026, 12, 29, 8);
  const alert = (
    after: Duration(seconds: 30),
    title: 'Prensa francesa · 0:30',
    body: 'Mexa',
    twice: false,
  );

  test('o padrão é o do aparelho', () {
    expect(createContainer().read(alertNotificationsProvider).active, isTrue);
  });

  test('no PWA, nada: o Safari não tem notificação local', () async {
    var calls = 0;
    final notifications = AlertNotifications(
      web: true,
      nativeSchedule: (_, _) async => calls++,
      nativeCancel: () async => calls++,
    );
    await notifications.schedule(start, [alert]);
    await notifications.cancel();
    expect(notifications.active, isFalse);
    expect(calls, 0);
  });

  test('no app do iPhone, agenda e cancela pelo sistema (#204)', () async {
    final scheduled = <(DateTime, List<AlertNotification>)>[];
    var cancelled = 0;
    final notifications = AlertNotifications(
      web: false,
      nativeSchedule: (start, alerts) async => scheduled.add((start, alerts)),
      nativeCancel: () async => cancelled++,
    );
    await notifications.schedule(start, []);
    expect(scheduled, isEmpty, reason: 'sem avisos, nada a agendar');
    await notifications.schedule(start, [alert]);
    await notifications.cancel();
    expect(notifications.active, isTrue);
    expect(scheduled.single.$1, start);
    expect(scheduled.single.$2, [alert]);
    expect(cancelled, 1);
  });
}
