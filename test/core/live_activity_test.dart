import 'package:brewdex/core/live_activity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/helpers.dart';

void main() {
  final brew = (
    method: 'Prensa francesa',
    window: 'período ideal 4:00–5:00',
    startedAt: DateTime.utc(2026, 12, 29, 8),
    target: (min: 240, max: 300),
    steps: [(at: 0, title: 'Despeje 450 g de água')],
    stepOf: ['etapa 1 de 1'],
    stepAt: ['aos 0:00'],
    restart: 'Recomeçar',
    stop: 'Parar',
  );

  test('o padrão é o do aparelho', () {
    expect(createContainer().read(liveActivityProvider).web, isFalse);
  });

  test('no PWA, nada', () async {
    final calls = <String>[];
    final live = LiveActivity(
      web: true,
      nativeStart: (_) async => calls.add('start'),
      nativeUpdate: (_) async => calls.add('update'),
      nativeEnd: () async => calls.add('end'),
      nativeRestart: (_) async => calls.add('restart'),
      nativeListen: (_) => calls.add('listen'),
    );
    await live.start(brew);
    await live.update(1);
    await live.end();
    await live.restart(brew.startedAt);
    live.listen(null);
    expect(calls, isEmpty);
  });

  test('no app do iPhone, abre, atualiza e fecha (#205)', () async {
    final calls = <Object>[];
    final live = LiveActivity(
      web: false,
      nativeStart: (brew) async => calls.add(brew),
      nativeUpdate: (current) async => calls.add(current),
      nativeEnd: () async => calls.add('end'),
      nativeRestart: (at) async => calls.add(at),
      nativeListen: (onAction) => calls.add(onAction ?? 'solto'),
    );
    Future<bool> onAction(String action, DateTime at) async => true;
    await live.start(brew);
    await live.update(1);
    await live.end();
    await live.restart(brew.startedAt);
    live
      ..listen(onAction)
      ..listen(null);
    expect(calls, [brew, 1, 'end', brew.startedAt, onAction, 'solto']);
  });
}
