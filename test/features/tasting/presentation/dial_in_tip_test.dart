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

    expect(
      find.text(ptText.dialInGrindFinerEspresso('25–32 s')),
      findsOneWidget,
    );
    // A s3 também teria dica, mas não é a mais recente.
    expect(
      find.text(ptText.dialInGrindCoarserEspresso('25–32 s')),
      findsNothing,
    );
    expect(find.byType(DialInTipBox), findsOneWidget);

    appRouter(tester).go(Routes.newShot('b1'));
    await tester.pumpAndSettle();
    expect(
      find.text(ptText.dialInGrindFinerEspresso('25–32 s')),
      findsOneWidget,
    );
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
        for (final reason in DialInReason.values) {
          for (final method in BrewMethod.values) {
            expect(
              dialInText(l10n, (tip: tip, reason: reason), shotOf(method)),
              isNotEmpty,
            );
          }
        }
      }
    }
    expect(
      dialInText(ptText, (
        tip: DialInTip.grindCoarser,
        reason: DialInReason.bitter,
      ), shotOf(BrewMethod.pourOver)),
      ptText.dialInGrindCoarser,
    );
    expect(
      dialInText(enText, (
        tip: DialInTip.moreDose,
        reason: DialInReason.sourFast,
      ), shotOf(BrewMethod.espresso)),
      'Sour and fast: with pre-ground coffee, use a bit more coffee next '
      'time (target 25–32 s).',
    );
    expect(
      dialInText(enText, (
        tip: DialInTip.lessDose,
        reason: DialInReason.bitterSlow,
      ), shotOf(BrewMethod.espresso)),
      'Bitter and slow: with pre-ground coffee, use a bit less coffee next '
      'time (target 25–32 s).',
    );
  });

  test('o alvo segue o estilo (#131)', () {
    expect(
      dialInText(ptText, (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sourFast,
      ), shotOf(BrewMethod.espresso, EspressoStyle.lungo)),
      'Ácido e rápido: moa mais fino na próxima (alvo 30–45 s).',
    );
    expect(
      dialInText(ptText, (
        tip: DialInTip.grindFiner,
        reason: DialInReason.sourAtRatio,
      ), shotOf(BrewMethod.espresso, EspressoStyle.ristretto)),
      'Ácido, e a proporção já está no alvo (1:1–1:1,5): moa mais fino na '
      'próxima.',
    );
    expect(
      dialInText(enText, (
        tip: DialInTip.lessDose,
        reason: DialInReason.bitterAtRatio,
      ), shotOf(BrewMethod.espresso)),
      'Bitter, and the ratio is already on target (1:1.8–1:2.5): with '
      'pre-ground coffee, use a bit less coffee next time.',
    );
  });
}

/// Uma extração só com o método e o estilo, para o texto da dica.
Shot shotOf(BrewMethod method, [EspressoStyle? style]) => Shot(
  id: 'x',
  beanId: 'b1',
  method: method,
  doseGrams: 18,
  yieldGrams: 36,
  style: style,
  createdAt: fixtureDate,
);
