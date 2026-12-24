import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/freshness_dot.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

Future<void> openForm(
  WidgetTester tester, {
  LocalStore? store,
  String location = Routes.newBean,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(beansData()),
  location: location,
  locales: locales,
  size: size,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    newIdProvider.overrideWithValue(() => 'novo'),
  ],
);

Finder field(String label) => find.widgetWithText(TextField, label);

/// Toca numa linha do rótulo (#146).
Future<void> openRow(WidgetTester tester, String label) =>
    tapOn(tester, find.widgetWithText(RecipeRow, label));

/// Na folha de texto aberta: digita e toca em "Pronto".
Future<void> typeInSheet(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    ),
    text,
  );
  await tester.pump();
  await tester.tap(find.text(ptText.choiceDone));
  await tester.pumpAndSettle();
}

/// Na folha de escolha aberta: escolhe e toca em "Pronto".
Future<void> chooseInSheet(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pump();
  await tester.tap(find.text(ptText.choiceDone));
  await tester.pumpAndSettle();
}

/// Abre "Mais detalhes".
Future<void> openMore(WidgetTester tester) =>
    tapOn(tester, find.text(ptText.shotMoreDetails));

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('salvar sem o obrigatório: erro nos campos, nada salvo', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store);

    await save(tester);

    expect(find.text(ptText.beanRoasterEmpty), findsOneWidget);
    expect(find.text(ptText.beanNameEmpty), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('cria o grão com todos os campos e abre o detalhe', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store);

    await tester.enterText(field(ptText.beanRoasterLabel), 'Nova Torrefação');
    await tester.enterText(field(ptText.beanNameLabel), 'Guji');
    await openRow(tester, ptText.beanOriginRow);
    await typeInSheet(tester, 'Etiópia');
    await openRow(tester, ptText.beanProcessLabel);
    // Cada processo explicado numa frase.
    expect(find.text(ptText.processWashedHint), findsOneWidget);
    await chooseInSheet(tester, ptText.processWashed);
    // O calendário abre em hoje; escolhe o dia 25.
    await openRow(tester, ptText.beanRoastedOnRow);
    await tester.tap(find.text('25'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('25/11'), findsOneWidget);
    await openMore(tester);
    await openRow(tester, ptText.beanVarietyLabel);
    await typeInSheet(tester, 'Heirloom');
    await tester.enterText(field(ptText.beanNotesLabel), 'Floral');
    await save(tester);

    final bean = savedData(store).beans.last;
    expect(bean.id, 'novo');
    expect(bean.roaster, 'Nova Torrefação');
    expect(bean.process, CoffeeProcess.washed);
    expect((bean.origin, bean.variety), ('Etiópia', 'Heirloom'));
    expect(bean.roastDate, DateTime(2026, 11, 25));
    expect(bean.notes, 'Floral');
    expect(find.byType(BeanDetailPane), findsOneWidget);
    expect(find.text('Guji Heirloom'), findsOneWidget);
  });

  testWidgets('a torrefação sugere as já digitadas', (tester) async {
    await openForm(tester);

    await tester.enterText(field(ptText.beanRoasterLabel), 'outra');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outra Torrefação'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Outra Torrefação'), findsOneWidget);

    // Enter com uma sugestão na tela escolhe a primeira.
    await tester.enterText(field('Outra Torrefação'), 'exem');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextField, 'Torrefação Exemplo'),
      findsOneWidget,
    );
  });

  testWidgets('grão novo: a data de abertura vem com hoje e pode mudar', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store);

    await openMore(tester);
    expect(find.text('28/11'), findsOneWidget);
    expect(find.text(ptText.beanOpenedDateHint), findsOneWidget);
    await tapOn(tester, find.text('28/11'));
    await tester.tap(find.text('21'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(field(ptText.beanRoasterLabel), 'Orfeu');
    await tester.enterText(field(ptText.beanNameLabel), 'Catucaí');
    await save(tester);

    final bean = savedData(store).beans.last;
    expect(bean.openedDate, DateTime(2026, 11, 21));
    expect(bean.roastDate, isNull);
  });

  testWidgets('a data de abertura pode ser limpa', (tester) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    await openMore(tester);
    expect(find.text('25/11'), findsOneWidget);
    await tapOn(tester, find.byTooltip(ptText.beanOpenedDateClear));
    await save(tester);

    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').openedDate,
      isNull,
    );
  });

  testWidgets('a data de torra pode ser limpa', (tester) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    expect(find.text('20/11'), findsOneWidget);
    await tester.tap(find.byTooltip(ptText.beanRoastDateClear));
    await tester.pumpAndSettle();
    expect(find.text('20/11'), findsNothing);
    await save(tester);

    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').roastDate,
      isNull,
    );
  });

  testWidgets('peso do pacote: inválido é recusado; com vírgula salva', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    await openMore(tester);
    expect(find.widgetWithText(RecipeRow, '250'), findsOneWidget);
    await openRow(tester, ptText.beanBagRow);
    await typeInSheet(tester, '0');
    await save(tester);
    expect(find.text(ptText.beanBagInvalid), findsOneWidget);
    expect(store.writes, 0);

    await openRow(tester, ptText.beanBagRow);
    await typeInSheet(tester, '340,5');
    await save(tester);
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').bagGrams,
      340.5,
    );
  });

  testWidgets('o peso na régua: os atalhos, o + e o "Sem peso" (v1.0.1)', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    await openMore(tester);
    await openRow(tester, ptText.beanBagRow);
    expect(find.text(ptText.beanBagHint), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '250 g'))
          .selected,
      isTrue,
    );
    await tester.tap(find.text('1 kg'));
    await tester.pump();
    expect(numberSheet(tester).display, '1000');
    await tester.tap(find.byTooltip(ptText.stepMore));
    await tester.pump();
    expect(numberSheet(tester).display, '1010');
    await tester.tap(find.text(ptText.actionDone));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RecipeRow, '1010'), findsOneWidget);

    await openRow(tester, ptText.beanBagRow);
    await tester.tap(find.text(ptText.bagNoWeight));
    await tester.pumpAndSettle();
    expect(find.byType(NumberSheet), findsNothing);
    await save(tester);
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').bagGrams,
      isNull,
    );
  });

  testWidgets('o peso vazio parte de 250 g na régua', (tester) async {
    await openForm(tester);

    await openMore(tester);
    await openRow(tester, ptText.beanBagRow);
    expect(numberSheet(tester).value, 250);
    await tester.tap(find.byTooltip(ptText.stepLess));
    await tester.pump();
    expect(numberSheet(tester).display, '240');
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      '0',
    );
    await tester.pump();
    await tester.tap(find.byTooltip(ptText.stepLess));
    await tester.pump();
    expect(numberSheet(tester).display, '0');
  });

  testWidgets('edita o grão e volta ao detalhe', (tester) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    expect(find.text(ptText.beanEditTitle), findsOneWidget);
    await tester.enterText(field('Mantiqueira'), 'Mantiqueira de Minas');
    await save(tester);

    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').name,
      'Mantiqueira de Minas',
    );
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('fechar sem salvar: o novo volta à lista', (tester) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store);
    await tester.enterText(field(ptText.beanNameLabel), 'Guji');

    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();

    expect(find.byType(BeansPage), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('fechar a edição volta ao grão', (tester) async {
    await openForm(tester, location: Routes.editBean('b1'));

    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();

    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('gravação que falha: avisa e fica no formulário', (tester) async {
    await openForm(
      tester,
      store: FailingLocalStore(storeWith(beansData()).raw),
    );
    await tester.enterText(field(ptText.beanRoasterLabel), 'X');
    await tester.enterText(field(ptText.beanNameLabel), 'Y');

    await save(tester);

    expect(find.text(ptText.saveError), findsOneWidget);
    expect(find.text(ptText.beanNew), findsOneWidget);
  });

  testWidgets('editar um grão que não existe', (tester) async {
    await openForm(tester, location: Routes.editBean('nada'));

    expect(find.text(ptText.beanNotFound), findsOneWidget);
  });

  testWidgets('em tela larga e em inglês', (tester) async {
    await openForm(tester, locales: const [english], size: expandedSize);

    expect(find.text(enText.beanNew), findsOneWidget);
    expect(find.text(enText.beanRoasterLabel), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('já moído (pó): liga no cadastro e aparece no grão (#64)', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b3'));

    await openMore(tester);
    expect(find.text(ptText.beanGroundHint), findsOneWidget);
    await tapOn(tester, find.text(ptText.beanGroundLabel));
    await tester.pumpAndSettle();
    await save(tester);

    expect(beanById(savedData(store), 'b3')!.ground, isTrue);
    // No rótulo do detalhe, "moído" embaixo do nome (#146).
    expect(find.text(ptText.labelGround), findsOneWidget);
    // E o pó aberto há 2 dias tem o frescor do pó.
    expect(
      tester.widget<FreshnessDot>(find.byType(FreshnessDot)).freshness,
      Freshness.openedRecently,
    );
  });

  testWidgets('a torra (#103): escolhe, aparece no grão e volta ao editar', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b3'));

    await openRow(tester, ptText.beanRoastLabel);
    await chooseInSheet(tester, ptText.roastMediumLight);
    await save(tester);

    expect(
      beanById(savedData(store), 'b3')!.roastLevel,
      RoastLevel.mediumLight,
    );
    expect(
      find.textContaining(
        ptText.beanRoastFact('média-clara'),
        findRichText: true,
      ),
      findsOneWidget,
    );

    await openForm(tester, store: store, location: Routes.editBean('b3'));
    expect(find.text(ptText.roastMediumLight), findsOneWidget);
  });

  testWidgets('as torras em inglês', (tester) async {
    expect(RoastLevel.values.map((level) => level.label(enText)), [
      'Light',
      'Medium-light',
      'Medium',
      'Medium-dark',
      'Dark',
    ]);
  });

  testWidgets('já moído em inglês', (tester) async {
    await openForm(tester, locales: const [english]);
    await tapOn(tester, find.text(enText.shotMoreDetails));

    expect(find.text(enText.beanGroundLabel), findsOneWidget);
    expect(find.text(enText.beanMoreDetailsHint), findsNothing);
    expect(enText.beanGround, 'Ground');
  });

  testWidgets('as folhas do rótulo: sugestões, "Não sei" e fechar (#146)', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b2'));

    // A origem sugere as de antes.
    await openRow(tester, ptText.beanOriginRow);
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'sul',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ActionChip, 'Sul de Minas'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RecipeRow, 'Sul de Minas'), findsOneWidget);

    // "Não sei" tira o processo.
    await openRow(tester, ptText.beanProcessLabel);
    await chooseInSheet(tester, ptText.beanProcessUnknown);
    expect(find.widgetWithText(RecipeRow, ptText.processWashed), findsNothing);

    // Fechar a folha sem "Pronto" não muda nada.
    await openRow(tester, ptText.beanRoastLabel);
    await tester.tap(find.text(ptText.roastDark));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RecipeRow, ptText.roastDark), findsNothing);

    // Enter no teclado vale como "Pronto"; a variedade sugere as de antes.
    await openMore(tester);
    await openRow(tester, ptText.beanVarietyLabel);
    expect(find.text('Catuaí Amarelo'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await save(tester);

    final bean = beanById(savedData(store), 'b2')!;
    expect(bean.origin, 'Sul de Minas');
    expect(bean.process, isNull);
    expect(bean.roastLevel, isNull);
  });

  testWidgets('as frases das escolhas em inglês', (tester) async {
    await openForm(tester, locales: const [english]);

    await tapOn(tester, find.widgetWithText(RecipeRow, enText.beanRoastLabel));
    expect(find.text(enText.roastLightHint), findsOneWidget);
    expect(find.text(enText.choiceDone), findsOneWidget);
  });
}
