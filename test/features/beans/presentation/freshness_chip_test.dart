import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/freshness_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/helpers.dart';

Widget chips() => Scaffold(
  body: Column(children: [for (final f in Freshness.values) FreshnessChip(f)]),
);

void main() {
  testWidgets('um texto por faixa', (tester) async {
    await pumpWidgetApp(tester, chips());

    for (final text in [
      ptText.freshResting,
      ptText.freshPeak,
      ptText.freshOpenedRecently,
      ptText.freshFinishSoon,
      ptText.freshPast,
    ]) {
      expect(find.text(text.toUpperCase()), findsOneWidget);
    }
  });

  testWidgets('carimbo (só contorno) até a hora de acabar; depois, fundo', (
    tester,
  ) async {
    await pumpWidgetApp(tester, chips());

    BoxDecoration decoration(Freshness f) =>
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: find.byWidget(
                      tester
                          .widgetList<FreshnessChip>(find.byType(FreshnessChip))
                          .firstWhere((c) => c.freshness == f),
                    ),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;

    for (final f in [
      Freshness.resting,
      Freshness.peak,
      Freshness.openedRecently,
    ]) {
      expect(decoration(f).border, isNotNull);
      expect(decoration(f).color, isNull);
    }
    for (final f in [Freshness.finishSoon, Freshness.past]) {
      expect(decoration(f).border, isNull);
      expect(decoration(f).color, isNotNull);
    }
  });

  testWidgets('em inglês', (tester) async {
    await pumpWidgetApp(tester, chips(), locale: english);

    expect(find.text(enText.freshResting.toUpperCase()), findsOneWidget);
    expect(find.text(enText.freshPeak.toUpperCase()), findsOneWidget);
    expect(find.text(enText.freshOpenedRecently.toUpperCase()), findsOneWidget);
    expect(find.text(enText.freshFinishSoon.toUpperCase()), findsOneWidget);
    expect(find.text(enText.freshPast.toUpperCase()), findsOneWidget);
  });
}
