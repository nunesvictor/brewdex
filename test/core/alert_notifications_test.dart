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
      nativeRemind: (
        _,
        _, {
        required title,
        required body,
        required route,
      }) async => calls++,
      nativeCancelReminder: (_) async => calls++,
      nativeListenTaps: (_) async => calls++,
    );
    await notifications.schedule(start, [alert]);
    await notifications.cancel();
    await notifications.remindTaste(
      's1',
      at: start,
      title: 't',
      body: 'b',
      route: '/r',
    );
    await notifications.cancelTaste('s1');
    await notifications.listenTaps((_) {});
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

  test('o lembrete de avaliar e o toque, pelo sistema (#232)', () async {
    final calls = <Object>[];
    void onTap(String route) {}
    final notifications = AlertNotifications(
      web: false,
      nativeRemind: (
        id,
        at, {
        required title,
        required body,
        required route,
      }) async => calls.add((id, at, title, body, route)),
      nativeCancelReminder: (id) async => calls.add(id),
      nativeListenTaps: (tap) async => calls.add(tap),
    );
    await notifications.remindTaste(
      's1',
      at: start,
      title: 'Como ficou o coado?',
      body: 'Toque para avaliar.',
      route: '/beans/b1/shots/s1/taste',
    );
    await notifications.cancelTaste('s1');
    await notifications.listenTaps(onTap);
    final id = AlertNotifications.reminderId('s1');
    expect(calls, [
      (
        id,
        start,
        'Como ficou o coado?',
        'Toque para avaliar.',
        '/beans/b1/shots/s1/taste',
      ),
      id,
      onTap,
    ]);
  });

  test('o número do lembrete é estável, positivo e cabe em 30 bits', () {
    final id = AlertNotifications.reminderId('s1');
    expect(AlertNotifications.reminderId('s1'), id);
    expect(AlertNotifications.reminderId('s2'), isNot(id));
    expect(id, inInclusiveRange(0, (1 << 30) - 1));
    expect(AlertNotifications.reminderId(''), 0x811c9dc5 & 0x3fffffff);
  });
}
