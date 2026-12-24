import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bag_left_card.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/bean_form_page.dart';
import 'package:brewdex/features/beans/presentation/bean_label.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/freshness_curve.dart';
import 'package:brewdex/features/beans/presentation/freshness_dot.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openBean(
  WidgetTester tester,
  String id, {
  LocalStore? store,
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(beansData()),
  size: size,
  locales: locales,
  location: Routes.bean(id),
  overrides: [clockProvider.overrideWithValue(() => today)],
);

Future<void> openMenu(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip(ptText.beanActions(name)));
  await tester.pumpAndSettle();
}

/// Um fato na linha do rótulo.
Finder fact(String text) => find.descendant(
  of: find.byType(LabelFacts),
  matching: find.textContaining(text, findRichText: true),
);

void main() {
  testWidgets('a origem que já está no nome não se repete (#127)', (
    tester,
  ) async {
    final data = beansData();
    final b1 = data.beans.first;
    await openBean(
      tester,
      'b1',
      store: storeWith(
        data.copyWith(
          beans: [
            b1.copyWith(name: 'Gourmet Sul de Minas', variety: null),
            ...data.beans.skip(1),
          ],
        ),
      ),
    );

    expect(find.text('Gourmet Sul de Minas'), findsOneWidget);
    expect(find.textContaining('Natural', findRichText: true), findsOneWidget);
    expect(find.text('Sul de Minas'), findsNothing);
  });

  testWidgets('mostra os dados do grão', (tester) async {
    await openBean(tester, 'b1');

    expect(find.text('TORREFAÇÃO EXEMPLO'), findsOneWidget);
    expect(find.text('Mantiqueira Catuaí Amarelo'), findsOneWidget);
    // O rótulo (#146): a origem embaixo do nome, e os fatos com o peso.
    expect(find.text('Sul de Minas'), findsOneWidget);
    expect(find.textContaining('Natural', findRichText: true), findsOneWidget);
    expect(fact('250 g'), findsOneWidget);
    // O frescor: a curva e a frase.
    expect(find.text(ptText.freshRoastedOn('20/11')), findsOneWidget);
    expect(find.byType(FreshnessCurve), findsOneWidget);
    expect(
      find.text('${ptText.freshBand(7, 35)} ${ptText.freshOpenedSentence(3)}'),
      findsOneWidget,
    );
    // Com as duas datas, o frescor vem da torra.
    // No detalhe do grão em grão, o peso no lugar da idade: sem o ponto.
    expect(find.byType(FreshnessDot), findsNothing);
    // 250 g menos uma dose de 18 g (#32).
    expect(find.text('Restam ~232 g'), findsOneWidget);
    expect(find.text('de 250 g'), findsOneWidget);
    expect(find.text('~12 doses de 18 g'), findsOneWidget);
    expect(find.text(ptText.bagEmpty), findsNothing);
    expect(find.text('Doce, chocolate ao leite.'), findsOneWidget);
    expect(find.text(ptText.beanShotCount(1)), findsOneWidget);
  });

  testWidgets('sem os opcionais, só o que existe', (tester) async {
    await openBean(tester, 'b3');

    expect(find.text('Sítio Exemplo'), findsOneWidget);
    // Sem torra, a curva conta pela abertura (v1.0.1).
    final curve = tester.widget<FreshnessCurve>(find.byType(FreshnessCurve));
    expect(curve.days, 2);
    expect(curve.band, (start: 0, end: 21));
    expect(curve.warnBand, (start: 21, end: 35));
    expect(curve.end, 52);
    // Em cima do ponto, só "hoje": a frase embaixo diz os dias.
    expect(curve.todayText, ptText.freshTodayOnly);
    expect(enText.freshTodayOnly, 'today');
    expect(
      curve.label,
      ptText.freshCurveOpenedLabel(ptText.freshOpenedRecently.toLowerCase(), 2),
    );
    expect(find.text(ptText.freshOpenedOn('26/11')), findsOneWidget);
    expect(
      find.text('${ptText.freshNoRoast} ${ptText.freshOpenedSentence(2)}'),
      findsOneWidget,
    );
    expect(fact(ptText.labelOpened(2)), findsOneWidget);
    expect(
      tester.widget<FreshnessDot>(find.byType(FreshnessDot)).freshness,
      Freshness.openedRecently,
    );
    expect(find.byType(BagLeftCard), findsNothing);
    expect(find.text(ptText.beanShotCount(0)), findsOneWidget);
  });

  testWidgets('Editar abre o formulário preenchido', (tester) async {
    await openBean(tester, 'b1');
    await openMenu(tester, 'Mantiqueira Catuaí Amarelo');
    await tester.tap(find.text(ptText.actionEdit));
    await tester.pumpAndSettle();

    expect(find.byType(BeanFormPage), findsOneWidget);
    expect(find.text(ptText.beanEditTitle), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Mantiqueira'), findsOneWidget);
  });

  testWidgets('Arquivar volta à lista e oferece Desfazer', (tester) async {
    final store = storeWith(beansData());
    await openBean(tester, 'b1', store: store);
    await openMenu(tester, 'Mantiqueira Catuaí Amarelo');
    await tester.tap(find.text(ptText.actionArchive));
    await tester.pumpAndSettle();

    expect(find.byType(BeansPage), findsOneWidget);
    expect(find.text('Mantiqueira Catuaí Amarelo'), findsNothing);
    expect(
      find.text(ptText.beanArchived('Mantiqueira Catuaí Amarelo')),
      findsOneWidget,
    );
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').archived,
      isTrue,
    );

    await tester.tap(find.text(ptText.actionUndo));
    await tester.pumpAndSettle();
    expect(find.text('Mantiqueira Catuaí Amarelo'), findsOneWidget);
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').archived,
      isFalse,
    );
  });

  testWidgets('pacote acabando: o Arquivar do quadro arquiva', (tester) async {
    final store = storeWith(beansData());
    await openBean(tester, 'b2', store: store);

    expect(find.text('Restam ~12 g'), findsOneWidget);
    expect(find.text('menos de 1 dose de 18 g'), findsOneWidget);
    expect(find.text(ptText.bagEmpty), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, ptText.actionArchive));
    await tester.pumpAndSettle();

    expect(find.byType(BeansPage), findsOneWidget);
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b2').archived,
      isTrue,
    );
  });

  testWidgets('o aviso de arquivado some sozinho', (tester) async {
    await openBean(tester, 'b1');
    await openMenu(tester, 'Mantiqueira Catuaí Amarelo');
    await tester.tap(find.text(ptText.actionArchive));
    await tester.pumpAndSettle();
    expect(
      find.text(ptText.beanArchived('Mantiqueira Catuaí Amarelo')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.text(ptText.beanArchived('Mantiqueira Catuaí Amarelo')),
      findsNothing,
    );
  });

  testWidgets('Arquivar que falha: avisa e fica no grão', (tester) async {
    await openBean(
      tester,
      'b1',
      store: FailingLocalStore(storeWith(beansData()).raw),
    );
    await openMenu(tester, 'Mantiqueira Catuaí Amarelo');
    await tester.tap(find.text(ptText.actionArchive));
    await tester.pumpAndSettle();

    expect(find.text(ptText.saveError), findsOneWidget);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('a variedade vai no título, com outra cor (#111)', (
    tester,
  ) async {
    await openBean(tester, 'b1');

    final title = tester.widget<Text>(find.text('Mantiqueira Catuaí Amarelo'));
    final variety = (title.textSpan! as TextSpan).children!.single as TextSpan;
    expect(variety.text, ' Catuaí Amarelo');
    expect(variety.style?.color, isNotNull);
    expect(find.text('Sul de Minas'), findsOneWidget);
  });

  testWidgets('a variedade igual ao nome não se repete', (tester) async {
    final data = updateBean(
      beansData(),
      'b1',
      (b) => b.copyWith(name: 'Catucaí', variety: 'catucaí'),
    );
    await openBean(tester, 'b1', store: storeWith(data));

    expect(find.text('Catucaí'), findsOneWidget);
    expect(find.text('Sul de Minas'), findsOneWidget);
  });

  testWidgets('grão arquivado: o menu só tem o novo pacote (#106)', (
    tester,
  ) async {
    await openBean(tester, 'b4');

    expect(find.text('Bourbon Amarelo'), findsOneWidget);
    expect(find.byType(FreshnessDot), findsNothing);
    await openMenu(tester, 'Bourbon Amarelo');
    expect(find.text(ptText.beanNewPack), findsOneWidget);
    expect(find.text(ptText.actionEdit), findsNothing);
    expect(find.text(ptText.actionArchive), findsNothing);
  });

  testWidgets('grão que não existe', (tester) async {
    await openBean(tester, 'nada');

    expect(find.text(ptText.beanNotFound), findsOneWidget);
  });

  testWidgets('em inglês', (tester) async {
    await openBean(tester, 'b1', locales: const [english]);

    expect(find.text(enText.freshRoastedOn('11/20')), findsOneWidget);
    expect(find.text(enText.freshTitle.toUpperCase()), findsOneWidget);
    expect(find.text(enText.shotsTitle.toUpperCase()), findsOneWidget);
  });
}
