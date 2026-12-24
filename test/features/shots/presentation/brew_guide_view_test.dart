import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/brew_guide_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// O relógio do teste: anda quando o teste manda ([wait]).
DateTime now = today;

Future<MemoryGuideStorage> open(
  WidgetTester tester, {
  BrewData? data,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) async {
  now = today;
  final guides = MemoryGuideStorage();
  await pumpFullApp(
    tester,
    size: size,
    store: storeWith(data ?? shotsData()),
    guideStorage: guides,
    location: Routes.newShot('b1'),
    locales: locales,
    overrides: [
      clockProvider.overrideWithValue(() => now),
      newIdProvider.overrideWithValue(() => 'novo'),
    ],
  );
  return guides;
}

Future<void> wait(WidgetTester tester, int seconds) async {
  now = now.add(Duration(seconds: seconds));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets('o primeiro espresso: o card vira convite (#145)', (
    tester,
  ) async {
    final data = shotsData();
    await open(tester, data: data.copyWith(shots: const <Shot>[]));

    expect(find.text(ptText.guideFirstEspresso), findsOneWidget);
    expect(find.text(ptText.guideFirstHint), findsOneWidget);
    expect(find.text(ptText.guideStartWith), findsOneWidget);
    expect(find.text(ptText.guideHowTo), findsNothing);
  });

  testWidgets('"Como fazer" mostra as etapas e liga o guia no cronômetro', (
    tester,
  ) async {
    final guides = await open(tester);

    // Já houve espresso: o botão de sempre, e o guia à mão.
    expect(find.text(ptText.shotStart), findsOneWidget);
    await tapOn(tester, find.text(ptText.guideHowTo));
    expect(find.text(ptText.guideHeatMachine), findsOneWidget);
    expect(find.text(ptText.guideGrind('18')), findsOneWidget);
    expect(
      find.text(
        '${ptText.guideGrindFine} '
        '${ptText.guideGrindOn('Kingrinder K6', '12')}',
      ),
      findsOneWidget,
    );
    expect(find.text(ptText.guideWatchScaleHint('36', 32)), findsOneWidget);

    // Liga e desliga: fica guardado no aparelho.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(guides.methods, {BrewMethod.espresso});
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(guides.methods, isEmpty);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // O cronômetro, com as etapas: as de antes e a do "Começar".
    await tapOn(tester, find.text(ptText.shotStart));
    expect(find.text(ptText.guideBefore.toUpperCase()), findsOneWidget);
    expect(find.text(ptText.guideTamp), findsOneWidget);
    expect(find.text(ptText.guideStartPump), findsOneWidget);
    expect(find.text(ptText.guideWatchScale), findsNothing);

    // Tocar marca como feita; tocar de novo desmarca. A da vez não marca.
    await tester.tap(find.text(ptText.guideTamp));
    await tester.pump();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text(ptText.guideTamp));
    await tester.pump();
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.tap(find.text(ptText.guideStartPump));
    await tester.pump();
    expect(find.byIcon(Icons.check), findsNothing);

    // Contando: a da vez em destaque e a próxima numa linha.
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 2);
    expect(find.text(ptText.guideNow(4, 5).toUpperCase()), findsOneWidget);
    expect(
      find.text(ptText.guideNext('8 s', ptText.guideWatchScale)),
      findsOneWidget,
    );
    await wait(tester, 8);
    expect(find.text(ptText.guideNow(5, 5).toUpperCase()), findsOneWidget);
    expect(find.text(ptText.guideWatchScaleHint('36', 32)), findsOneWidget);
    await wait(tester, 1);

    // Parado, sai o guia e vem a folha do fim.
    await tester.tap(find.text(ptText.timerStop));
    await tester.pumpAndSettle();
    expect(find.byType(GuideNowCard), findsNothing);
  });

  testWidgets('em inglês e na tela larga', (tester) async {
    await open(tester, size: expandedSize, locales: const [english]);

    await tapOn(tester, find.text(enText.guideHowTo));
    expect(find.text(enText.guideHeatMachine), findsOneWidget);
    expect(find.text(enText.guideShowInTimer), findsOneWidget);
    expect(find.text(enText.guideTampHint), findsOneWidget);
  });
}
