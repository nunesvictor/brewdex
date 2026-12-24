import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/helpers.dart';

/// Uma régua de gramas de 0,1 em 0,1, num valor que a própria régua muda.
class _Scale extends StatefulWidget {
  const _Scale({this.start = 18, this.enabled = true});

  final double start;
  final bool enabled;

  @override
  State<_Scale> createState() => _ScaleState();
}

class _ScaleState extends State<_Scale> {
  late double value = widget.start;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: NumberSheet(
      title: 'Dose',
      value: value,
      display: value.toStringAsFixed(1),
      unit: 'g',
      step: .1,
      format: (v) => v.toStringAsFixed(1),
      band: (min: 18, max: 19),
      status: (text: 'no alvo', onTarget: true),
      hints: const ['dica'],
      onStep: widget.enabled
          ? (delta) => setState(
              () => value = ((value + delta * .1) * 10).roundToDouble() / 10,
            )
          : null,
      field: const TextField(),
    ),
  );
}

double valueOf(WidgetTester tester) =>
    tester.widget<NumberRuler>(find.byType(NumberRuler)).value;

void main() {
  test('a frase da faixa: no alvo e para que lado', () {
    const band = (min: 25.0, max: 32.0);
    String text(double v, TargetWords w) =>
        targetStatus(ptText, v, band, w, '25–32 s').text;

    expect(
      targetStatus(ptText, 28, band, TargetWords.time, 'x').onTarget,
      true,
    );
    expect(text(28, TargetWords.time), ptText.targetOn('25–32 s'));
    expect(text(20, TargetWords.time), ptText.targetShorter('25–32 s'));
    expect(text(40, TargetWords.time), ptText.targetLonger('25–32 s'));
    expect(text(20, TargetWords.amount), ptText.targetLess('25–32 s'));
    expect(text(40, TargetWords.amount), ptText.targetMore('25–32 s'));
    expect(text(20, TargetWords.temperature), ptText.targetColder('25–32 s'));
    expect(text(40, TargetWords.temperature), ptText.targetHotter('25–32 s'));
    expect(
      enText.targetHotter('90–96 °C'),
      'hotter than the target · 90–96 °C',
    );
    // A borda da faixa é dentro: 0,1 somado não dá exato.
    expect(
      targetStatus(
        ptText,
        0.1 * 3,
        (min: .3, max: 1),
        TargetWords.amount,
        '',
      ).onTarget,
      true,
    );
  });

  testWidgets('arrastar para a esquerda aumenta, um passo a cada 16 px', (
    tester,
  ) async {
    await pumpWidgetApp(tester, const _Scale());

    await tester.timedDrag(
      find.byType(NumberRuler),
      const Offset(-80, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(valueOf(tester), closeTo(18.5, 1e-9));

    await tester.timedDrag(
      find.byType(NumberRuler),
      const Offset(48, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(valueOf(tester), closeTo(18.2, 1e-9));
  });

  testWidgets('soltando com força, a régua segue sozinha e para', (
    tester,
  ) async {
    await pumpWidgetApp(tester, const _Scale());

    await tester.fling(find.byType(NumberRuler), const Offset(-60, 0), 1500);
    await tester.pumpAndSettle();
    expect(valueOf(tester), greaterThan(18.4));
  });

  testWidgets('não passa do zero', (tester) async {
    await pumpWidgetApp(tester, const _Scale(start: .2));

    await tester.fling(find.byType(NumberRuler), const Offset(200, 0), 2000);
    await tester.pumpAndSettle();
    expect(valueOf(tester), 0);
  });

  testWidgets('o − e o +: um toque, um passo; segurando, repete', (
    tester,
  ) async {
    await pumpWidgetApp(tester, const _Scale());

    await tester.tap(find.byTooltip(ptText.stepMore));
    await tester.pump();
    expect(valueOf(tester), closeTo(18.1, 1e-9));
    await tester.tap(find.byTooltip(ptText.stepLess));
    await tester.pump();
    expect(valueOf(tester), closeTo(18, 1e-9));

    final hold = await tester.startGesture(
      tester.getCenter(find.byTooltip(ptText.stepMore)),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 400));
    await hold.up();
    await tester.pumpAndSettle();
    final held = valueOf(tester);
    expect(held, greaterThan(18.2));
    // Soltou: parou de repetir.
    await tester.pump(const Duration(seconds: 1));
    expect(valueOf(tester), held);

    // O dedo que sai pela rolagem também para.
    final slip = await tester.startGesture(
      tester.getCenter(find.byTooltip(ptText.stepLess)),
    );
    await slip.cancel();
    await tester.pump(const Duration(seconds: 1));
    expect(valueOf(tester), held);
  });

  testWidgets('no leitor de tela, a régua é um controle deslizante', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpWidgetApp(tester, const _Scale(start: 0));

    final node = tester.getSemantics(find.byType(NumberRuler));
    expect(node.label, 'Dose');
    expect(node.value, '0.0');
    expect(node.increasedValue, '0.1');
    expect(node.decreasedValue, '0.0');
    final slider = find.semantics.byLabel('Dose');
    tester.semantics.increase(slider);
    await tester.pump();
    expect(valueOf(tester), closeTo(.1, 1e-9));
    tester.semantics.decrease(slider);
    await tester.pump();
    expect(valueOf(tester), 0);
    handle.dispose();
  });

  testWidgets('sem passos: a régua e os botões param', (tester) async {
    await pumpWidgetApp(tester, const _Scale(enabled: false));

    await tester.drag(find.byType(NumberRuler), const Offset(-80, 0));
    await tester.tap(find.byTooltip(ptText.stepMore));
    await tester.pumpAndSettle();
    expect(valueOf(tester), 18);
    expect(find.text('dica'), findsOneWidget);
    expect(find.text('no alvo'), findsOneWidget);
  });

  testWidgets('a folha fecha no Pronto, e não arrastando', (tester) async {
    await pumpWidgetApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showNumberSheet(
              context,
              builder: (context, redraw) => NumberSheet(
                title: 'Peso',
                value: 0,
                display: '',
                step: 10,
                format: (v) => '${v.round()}',
                field: const SizedBox(),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('—', findRichText: true), findsOneWidget);
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.enableDrag, isFalse);

    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    expect(find.byType(NumberSheet), findsNothing);
  });

  test('a régua só repinta quando muda', () {
    RulerPainter painter({double value = 1}) => RulerPainter(
      value: value,
      drift: 0,
      step: 1,
      labelEvery: 5,
      format: (v) => '$v',
      ink: Colors.black,
      line: Colors.black,
      bandColor: Colors.black,
      marker: Colors.black,
      textStyle: const TextStyle(),
    );
    expect(painter().shouldRepaint(painter()), isFalse);
    expect(painter().shouldRepaint(painter(value: 2)), isTrue);
  });
}
