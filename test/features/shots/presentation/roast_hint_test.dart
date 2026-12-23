import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/roast_hint_box.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// O Mantiqueira (b1) de torra média, com a referência no Comandante; o
/// Cerrado (b2), média-clara, ainda sem extração.
BrewData roastData() {
  final data = shotsData();
  return data.copyWith(
    beans: [
      for (final bean in data.beans)
        bean.copyWith(
          roastLevel: bean.id == 'b1'
              ? RoastLevel.medium
              : RoastLevel.mediumLight,
        ),
    ],
  );
}

Bean b(String name, RoastLevel level) => Bean(
  id: name,
  roaster: 'Orfeu',
  name: name,
  createdAt: fixtureDate,
  roastLevel: level,
);

Future<void> open(
  WidgetTester tester,
  String location, {
  BrewData? data,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: storeWith(data ?? roastData()),
  location: location,
  locales: locales,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

void main() {
  group('os textos', () {
    final cat = b('Catucaí', RoastLevel.medium);

    test('a direção, sem números e sem "muito"', () {
      String? compare(int steps) => roastCompareText(ptText, (
        level: RoastLevel.medium,
        base: cat,
        steps: steps,
      ), 'Oster');

      expect(compare(0), ptText.roastHintSame('Catucaí', 'Oster'));
      expect(
        compare(-1),
        'Comece um pouco mais fino que no Catucaí (torra média), no Oster.',
      );
      expect(compare(-3), contains(ptText.roastFiner));
      expect(compare(1), contains(ptText.roastSlightlyCoarser));
      expect(compare(2), contains(' ${ptText.roastCoarser} '));
      expect(
        roastCompareText(ptText, (
          level: RoastLevel.medium,
          base: null,
          steps: 0,
        ), 'Oster'),
        isNull,
      );
    });

    test('a linha geral de cada torra, com e sem pó', () {
      expect(
        roastGeneralText(ptText, RoastLevel.mediumLight, ground: false),
        ptText.roastGeneralLight('média-clara'),
      );
      expect(
        roastGeneralText(enText, RoastLevel.light, ground: true),
        'For a light roast: water at 93–96 °C, ratio up to 1:2.5.',
      );
      expect(
        roastGeneralText(ptText, RoastLevel.medium, ground: true),
        ptText.roastGeneralMedium('média'),
      );
      expect(
        roastGeneralText(ptText, RoastLevel.dark, ground: false),
        ptText.roastGeneralDark('escura'),
      );
      expect(
        roastGeneralText(ptText, RoastLevel.mediumDark, ground: true),
        ptText.roastGeneralDarkGround('média-escura'),
      );
    });
  });

  testWidgets('primeiro espresso: a linha geral; no mesmo moedor, compara', (
    tester,
  ) async {
    await open(tester, Routes.newShot('b2'));

    expect(
      find.text(ptText.roastHintTitle('Cerrado Mineiro', 'média-clara')),
      findsOneWidget,
    );
    expect(find.text(ptText.roastGeneralLight('média-clara')), findsOneWidget);
    // O moedor da nova é o Kingrinder; a referência do Mantiqueira é no
    // Comandante: nada a comparar.
    expect(find.textContaining('Mantiqueira'), findsNothing);

    // O moedor se troca no ajuste grande da regulagem (#142).
    await openDial(tester, ptText.shotGrindLabel);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Comandante'));
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Comece um pouco mais fino que no Mantiqueira (torra média), '
        'no Comandante.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('os Varietais: o grão com a variedade, no título, na dica e '
      'no subtítulo (#111)', (tester) async {
    final data = roastData();
    await open(
      tester,
      Routes.newShot('b2'),
      data: data.copyWith(
        grinders: [data.grinders.last],
        beans: [
          for (final bean in data.beans)
            bean.copyWith(
              name: 'Varietais',
              variety: bean.id == 'b1' ? 'Japy' : 'Acauã',
            ),
        ],
      ),
    );

    expect(find.text('Varietais Acauã'), findsOneWidget);
    expect(
      find.text(ptText.roastHintTitle('Varietais Acauã', 'média-clara')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Comece um pouco mais fino que no Varietais Japy (torra média), '
        'no Comandante.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('com extração de onde partir, no coado ou sem torra: nada', (
    tester,
  ) async {
    await open(tester, Routes.newShot('b1'));
    expect(find.byType(RoastHintBox), findsNothing);

    await open(tester, Routes.newShot('b2', method: BrewMethod.pourOver));
    expect(find.byType(RoastHintBox), findsNothing);

    await open(tester, Routes.newShot('b2'), data: shotsData());
    expect(find.byType(RoastHintBox), findsNothing);
  });

  testWidgets('em inglês', (tester) async {
    await open(tester, Routes.newShot('b2'), locales: const [english]);

    expect(
      find.text(enText.roastHintTitle('Cerrado Mineiro', 'medium-light')),
      findsOneWidget,
    );
  });
}
