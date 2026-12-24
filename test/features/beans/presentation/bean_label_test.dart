import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bag_left_card.dart';
import 'package:brewdex/features/beans/presentation/bean_label.dart';
import 'package:brewdex/features/beans/presentation/freshness_curve.dart';
import 'package:brewdex/features/beans/presentation/freshness_dot.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> open(
  WidgetTester tester,
  BrewData data,
  String location, {
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: storeWith(data),
  location: location,
  locales: locales,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

/// O Mantiqueira (b1) como pacote de pó, com a origem e o peso.
BrewData groundData() =>
    updateBean(beansData(), 'b1', (b) => b.copyWith(ground: true));

void main() {
  testWidgets('o pó no rótulo: "moído, 250 g", a abertura e o que resta', (
    tester,
  ) async {
    await open(tester, groundData(), Routes.home);

    expect(
      find.text('Sul de Minas · ${ptText.labelGround}, 250 g'),
      findsOneWidget,
    );
    expect(
      find.textContaining(ptText.labelOpened(3), findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(ptText.labelLeft('232'), findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('o pó no detalhe: a faixa do pó e sem o que resta no rótulo', (
    tester,
  ) async {
    await open(tester, groundData(), Routes.bean('b1'));

    expect(
      find.text(
        '${ptText.freshBandGround(30)} ${ptText.freshOpenedSentence(3)}',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(ptText.labelLeft('232'), findRichText: true),
      findsNothing,
    );
  });

  testWidgets('descansando e bem passado: a curva e o leitor de tela', (
    tester,
  ) async {
    final data = updateBean(
      updateBean(
        beansData(),
        'b1',
        (b) => b.copyWith(roastDate: DateTime(2026, 11, 26)),
      ),
      'b2',
      (b) => b.copyWith(roastDate: DateTime(2026, 8, 10)),
    );
    await open(tester, data, Routes.bean('b1'));
    expect(
      tester.widget<FreshnessCurve>(find.byType(FreshnessCurve)).label,
      ptText.freshCurveLabel(ptText.freshResting.toLowerCase(), 2),
    );
    expect(find.text(ptText.freshToday(2)), findsNothing);

    await open(tester, data, Routes.bean('b2'), locales: const [english]);
    expect(
      tester.widget<FreshnessCurve>(find.byType(FreshnessCurve)).label,
      enText.freshCurveLabel(enText.freshPast.toLowerCase(), 110),
    );
  });

  testWidgets('o ponto do frescor: as cores e o nome para o leitor de tela', (
    tester,
  ) async {
    const fact = (text: '40 dias', bold: '40', age: true);
    final semantics = tester.ensureSemantics();
    await pumpWidgetApp(
      tester,
      Scaffold(
        body: Column(
          children: [
            for (final f in Freshness.values)
              LabelFacts(
                facts: const [fact],
                freshness: f,
                color: Colors.black,
              ),
          ],
        ),
      ),
    );

    BoxDecoration of(Freshness f) =>
        tester
                .widget<Container>(
                  find.descendant(
                    of: find.byWidgetPredicate(
                      (w) => w is FreshnessDot && w.freshness == f,
                    ),
                    matching: find.byType(Container),
                  ),
                )
                .decoration!
            as BoxDecoration;
    expect(of(Freshness.resting).color, isNull);
    expect(of(Freshness.resting).border, isNotNull);
    for (final f in Freshness.values.skip(1)) {
      expect(of(f).color, isNotNull);
    }
    // A palavra só quando pede uma ação.
    expect(
      find.textContaining(
        '· ${ptText.freshFinishSoon.toLowerCase()}',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '· ${ptText.freshPast.toLowerCase()}',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.textContaining('·', findRichText: true), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp(ptText.freshResting)), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('o ponto em inglês', (tester) async {
    await pumpWidgetApp(
      tester,
      const Scaffold(
        body: LabelFacts(
          facts: [
            (text: 'Natural', bold: 'Natural', age: false),
            (text: '40 days', bold: '40', age: true),
          ],
          freshness: Freshness.past,
          reference: true,
          color: Colors.black,
        ),
      ),
      locale: english,
    );
    expect(
      find.textContaining(
        '40 days · ${enText.freshPast.toLowerCase()}',
        findRichText: true,
      ),
      findsOneWidget,
    );
    // A idade que pede uma ação vem antes da torra.
    expect(
      tester.widget<RichText>(find.byType(RichText).first).text.toPlainText(),
      startsWith('\uFFFC\uFFFC40 days'),
    );
    expect(find.text('★'), findsOneWidget);
  });

  testWidgets('o pó sem torra: a curva pela abertura, já no "acabe logo"', (
    tester,
  ) async {
    final data = updateBean(
      groundData(),
      'b1',
      (b) => b.copyWith(roastDate: null, openedDate: DateTime(2026, 11, 18)),
    );
    await open(tester, data, Routes.bean('b1'), locales: const [english]);

    final curve = tester.widget<FreshnessCurve>(find.byType(FreshnessCurve));
    expect(curve.band, (start: 0, end: 7));
    expect(curve.warnBand, (start: 7, end: 14));
    expect(
      curve.point,
      isNot(AppColors.of(tester.element(find.byType(FreshnessCurve))).label),
    );
    expect(
      curve.label,
      enText.freshCurveOpenedLabel(enText.freshFinishSoon.toLowerCase(), 10),
    );
  });

  test('a faixa do auge e a régua da curva', () {
    final bean = beansData().beans.first;
    expect(peakDays(bean), (start: 7, end: 35));
    expect(peakDays(bean.copyWith(ground: true)), (start: 0, end: 30));
    expect(curveEnd(0), 60);
    expect(curveEnd(57), 70);
    expect(curveEnd(400), 120);
  });

  test('as origens e as variedades já digitadas', () {
    final data = beansData();
    expect(knownOrigins(data), ['Sul de Minas']);
    expect(knownVarieties(data), ['Catuaí Amarelo']);
  });

  test('os desenhos só repintam quando mudam', () {
    const ink = Colors.black;
    FreshnessCurvePainter curve({int days = 10}) => FreshnessCurvePainter(
      days: days,
      band: (start: 7, end: 35),
      ink: ink,
      muted: ink,
      bandColor: ink,
      point: ink,
      todayText: 'hoje',
      peakText: 'NO AUGE',
    );
    expect(curve().shouldRepaint(curve()), isFalse);
    expect(curve().shouldRepaint(curve(days: 11)), isTrue);
    expect(openedCurveEnd(14), 21);
    expect(openedCurveEnd(35), 52);
    const bag = BagPainter(fraction: .5, ink: ink, coffee: ink);
    expect(bag.shouldRepaint(bag), isFalse);
    expect(
      bag.shouldRepaint(const BagPainter(fraction: .4, ink: ink, coffee: ink)),
      isTrue,
    );
  });
}
