import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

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
    await tester.enterText(field(ptText.beanOriginLabel), 'Etiópia');
    await tester.enterText(field(ptText.beanVarietyLabel), 'Heirloom');
    await tester.enterText(field(ptText.beanNotesLabel), 'Floral');
    await tester.ensureVisible(find.text(ptText.beanProcessUnknown));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.beanProcessUnknown));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.processWashed).last);
    await tester.pumpAndSettle();
    // O calendário abre em hoje; escolhe o dia 25.
    await tester.tap(find.text(ptText.beanRoastDateLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('25/11/2026'), findsOneWidget);
    await save(tester);

    final bean = savedData(store).beans.last;
    expect(bean.id, 'novo');
    expect(bean.roaster, 'Nova Torrefação');
    expect(bean.process, CoffeeProcess.washed);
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

    expect(find.text('28/11/2026'), findsOneWidget);
    expect(find.text(ptText.beanOpenedDateHint), findsOneWidget);
    await tester.tap(find.text('28/11/2026'));
    await tester.pumpAndSettle();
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

    expect(find.text('25/11/2026'), findsOneWidget);
    await tester.tap(find.byTooltip(ptText.beanOpenedDateClear));
    await tester.pumpAndSettle();
    await save(tester);

    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').openedDate,
      isNull,
    );
  });

  testWidgets('a data de torra pode ser limpa', (tester) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b1'));

    expect(find.text('20/11/2026'), findsOneWidget);
    await tester.tap(find.byTooltip(ptText.beanRoastDateClear));
    await tester.pumpAndSettle();
    expect(find.text('20/11/2026'), findsNothing);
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

    expect(find.widgetWithText(TextField, '250'), findsOneWidget);
    await tester.enterText(field('250'), '0');
    await save(tester);
    expect(find.text(ptText.beanBagInvalid), findsOneWidget);
    expect(store.writes, 0);

    await tester.enterText(field(ptText.beanBagLabel), '340,5');
    await save(tester);
    expect(
      savedData(store).beans.firstWhere((b) => b.id == 'b1').bagGrams,
      340.5,
    );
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

    expect(find.text(ptText.beanGroundHint), findsOneWidget);
    await tester.tap(find.text(ptText.beanGroundLabel));
    await tester.pumpAndSettle();
    await save(tester);

    expect(beanById(savedData(store), 'b3')!.ground, isTrue);
    // No detalhe, "Pó" abre a linha dos fatos.
    expect(find.text(ptText.beanGround), findsOneWidget);
    // E o pó aberto há 2 dias tem o frescor do pó.
    expect(find.text(ptText.freshOpenedRecently.toUpperCase()), findsOneWidget);
  });

  testWidgets('a torra (#103): escolhe, aparece no grão e volta ao editar', (
    tester,
  ) async {
    final store = storeWith(beansData());
    await openForm(tester, store: store, location: Routes.editBean('b3'));

    await tester.ensureVisible(find.text(ptText.beanRoastUnknown));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.beanRoastUnknown));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.roastMediumLight).last);
    await tester.pumpAndSettle();
    await save(tester);

    expect(
      beanById(savedData(store), 'b3')!.roastLevel,
      RoastLevel.mediumLight,
    );
    expect(
      find.textContaining(ptText.beanRoastFact('média-clara')),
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

    expect(find.text(enText.beanGroundLabel), findsOneWidget);
    expect(enText.beanGround, 'Ground');
  });
}
