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
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('descansando tem contorno; as outras, fundo', (tester) async {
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

    expect(decoration(Freshness.resting).border, isNotNull);
    expect(decoration(Freshness.resting).color, Colors.transparent);
    expect(decoration(Freshness.past).border, isNull);
  });

  testWidgets('em inglês', (tester) async {
    await pumpWidgetApp(tester, chips(), locale: english);

    expect(find.text(enText.freshResting), findsOneWidget);
    expect(find.text(enText.freshPeak), findsOneWidget);
    expect(find.text(enText.freshOpenedRecently), findsOneWidget);
    expect(find.text(enText.freshFinishSoon), findsOneWidget);
    expect(find.text(enText.freshPast), findsOneWidget);
  });
}
