import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/dial_in.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

/// [shotsData]: s1 (a mais recente do Mantiqueira, 28 s) ácida e rápida;
/// s3 (mais antiga) amarga e lenta.
BrewData sourShots() {
  final base = shotsData();
  return base.copyWith(
    shots: [
      for (final s in base.shots)
        switch (s.id) {
          's1' => s.copyWith(timeSeconds: 21, acidity: TasteLevel.high),
          's3' => s.copyWith(bitterness: TasteLevel.high),
          _ => s,
        },
    ],
  );
}

void main() {
  testWidgets('a dica só na mais recente; e na próxima extração (#78)', (
    tester,
  ) async {
    await pumpFullApp(
      tester,
      store: storeWith(sourShots()),
      location: Routes.bean('b1'),
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(find.text(ptText.dialInGrindFinerEspresso), findsOneWidget);
    // A s3 também teria dica, mas não é a mais recente.
    expect(find.text(ptText.dialInGrindCoarserEspresso), findsNothing);
    expect(find.byType(DialInTipBox), findsOneWidget);

    appRouter(tester).go(Routes.newShot('b1'));
    await tester.pumpAndSettle();
    expect(find.text(ptText.dialInGrindFinerEspresso), findsOneWidget);
  });

  testWidgets('coado de pó de pacote: a dica fala da água', (tester) async {
    final base = shotsData();
    final data = base.copyWith(
      beans: [for (final b in base.beans) b.copyWith(ground: true)],
      shots: [
        ...base.shots,
        Shot(
          id: 'c',
          beanId: 'b2',
          method: BrewMethod.pourOver,
          doseGrams: 30,
          yieldGrams: 480,
          bitterness: TasteLevel.high,
          createdAt: DateTime(2026, 11, 28, 9).toUtc(),
        ),
      ],
    );
    await pumpFullApp(
      tester,
      store: storeWith(data),
      location: Routes.bean('b2'),
      locales: const [english],
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(find.text(enText.dialInMoreWater), findsOneWidget);
  });

  test('o texto de cada dica, nos dois idiomas', () {
    for (final l10n in [ptText, enText]) {
      for (final tip in DialInTip.values) {
        for (final method in BrewMethod.values) {
          expect(
            dialInText(l10n, (tip: tip, reason: DialInReason.sour), method),
            isNotEmpty,
          );
        }
      }
    }
    expect(
      dialInText(ptText, (
        tip: DialInTip.grindCoarser,
        reason: DialInReason.bitter,
      ), BrewMethod.pourOver),
      ptText.dialInGrindCoarser,
    );
    expect(
      dialInText(enText, (
        tip: DialInTip.moreDose,
        reason: DialInReason.sourFast,
      ), BrewMethod.espresso),
      'Sour and fast: with pre-ground coffee, use a bit more coffee next '
      'time (target 25–32 s).',
    );
    expect(
      dialInText(enText, (
        tip: DialInTip.lessDose,
        reason: DialInReason.bitterSlow,
      ), BrewMethod.espresso),
      'Bitter and slow: with pre-ground coffee, use a bit less coffee next '
      'time (target 25–32 s).',
    );
  });
}
