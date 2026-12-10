import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/roast_hint_box.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

/// O Mantiqueira (b1, aberto em 20/11) com a referência de espresso (s2) e
/// um coado sem referência; o novo pacote dele (b3), ainda sem extração.
BrewData packData() {
  final data = shotsData();
  return data.copyWith(
    beans: [
      for (final bean in data.beans)
        if (bean.id == 'b1')
          bean.copyWith(
            openedDate: DateTime(2026, 11, 20),
            roastLevel: RoastLevel.medium,
          )
        else
          bean,
      Bean(
        id: 'b3',
        roaster: 'Torrefação Exemplo',
        name: 'Mantiqueira',
        createdAt: DateTime(2026, 11, 28, 8).toUtc(),
        roastLevel: RoastLevel.medium,
        previousBeanId: 'b1',
      ),
    ],
    shots: [
      ...data.shots,
      Shot(
        id: 'p1',
        beanId: 'b1',
        method: BrewMethod.pourOver,
        doseGrams: 15,
        yieldGrams: 250,
        timeSeconds: 180,
        createdAt: DateTime(2026, 11, 26, 8).toUtc(),
        grinderId: 'g1',
        grindSetting: '24',
      ),
    ],
  );
}

Finder field(String label) => find.widgetWithText(TextField, label);

String valueOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

Future<void> open(
  WidgetTester tester,
  String location, {
  LocalStore? store,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(packData()),
  location: location,
  locales: locales,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

void main() {
  testWidgets('o primeiro espresso parte da referência do pacote anterior, '
      'sem a dica pela torra', (tester) async {
    final store = storeWith(packData());
    await open(tester, Routes.newShot('b3'), store: store);

    expect(
      find.text(ptText.shotPrefilledPreviousPack('20/11')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.text(ptText.shotTimeReference(24)), findsOneWidget);
    expect(find.byType(RoastHintBox), findsNothing);
    // A receita da referência (s2), no moedor dela.
    expect(valueOf(tester, ptText.shotDoseLabel), '18,5');
    expect(find.text('Comandante'), findsOneWidget);

    await tester.enterText(field(ptText.shotTimeLabel), '26');
    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();
    final saved = savedData(store).shots.singleWhere((s) => s.id == 'novo');
    expect(saved.beanId, 'b3');
    expect(saved.doseGrams, 18.5);
    expect(saved.grinderId, 'g2');
  });

  testWidgets('o primeiro coado: sem referência, a última do pacote anterior', (
    tester,
  ) async {
    await open(tester, Routes.newShot('b3', method: BrewMethod.pourOver));

    expect(
      find.text(ptText.shotPrefilledPreviousPackLatest('20/11')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(valueOf(tester, ptText.pourOverDoseLabel), startsWith('15'));
  });

  testWidgets('com extração própria, parte dela', (tester) async {
    final data = packData();
    await open(
      tester,
      Routes.newShot('b3'),
      store: storeWith(
        data.copyWith(
          shots: [
            ...data.shots,
            Shot(
              id: 'n1',
              beanId: 'b3',
              doseGrams: 17,
              yieldGrams: 36,
              timeSeconds: 30,
              createdAt: DateTime(2026, 11, 28, 9).toUtc(),
            ),
          ],
        ),
      ),
    );

    expect(find.textContaining('pacote anterior'), findsNothing);
    expect(valueOf(tester, ptText.shotDoseLabel), startsWith('17'));
  });

  testWidgets('em inglês', (tester) async {
    await open(tester, Routes.newShot('b3'), locales: const [english]);

    expect(
      find.text("Filled in from the previous pack's reference (opened 11/20)."),
      findsOneWidget,
    );
  });
}
