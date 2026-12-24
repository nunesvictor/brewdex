import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// O Mantiqueira (b1) com a torra, o pó e as notas do pacote.
BrewData packData() => updateBean(
  beansData(),
  'b1',
  (b) =>
      b.copyWith(roastLevel: RoastLevel.medium, packNotes: const ['chocolate']),
);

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

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('do ⋯ do grão, o cadastro já preenchido; salvar arquiva o '
      'anterior', (tester) async {
    final store = storeWith(packData());
    await open(tester, Routes.bean('b1'), store: store);

    await tester.tap(
      find.byTooltip(ptText.beanActions('Mantiqueira Catuaí Amarelo')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.beanNewPack));
    await tester.pumpAndSettle();

    expect(
      find.text(ptText.beanNewPackTitle('Mantiqueira Catuaí Amarelo')),
      findsOneWidget,
    );
    expect(find.text(ptText.beanNewPackCopied('25/11')), findsOneWidget);
    expect(field('Torrefação Exemplo'), findsOneWidget);
    expect(field('Mantiqueira'), findsOneWidget);
    // O rótulo em linhas (#146); o raro em "Mais detalhes".
    expect(find.widgetWithText(RecipeRow, 'Sul de Minas'), findsOneWidget);
    expect(find.widgetWithText(RecipeRow, ptText.roastMedium), findsOneWidget);
    await tapOn(tester, find.text(ptText.shotMoreDetails));
    expect(find.widgetWithText(RecipeRow, 'Catuaí Amarelo'), findsOneWidget);
    expect(find.widgetWithText(RecipeRow, '250'), findsOneWidget);
    // As datas e as anotações são do pacote: vazias.
    expect(find.widgetWithText(RecipeRow, '25/11'), findsNothing);
    expect(find.widgetWithText(RecipeRow, '20/11'), findsNothing);
    expect(find.text('Doce, chocolate ao leite.'), findsNothing);

    await tester.scrollUntilVisible(
      find.text(ptText.beanArchivePrevious),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(ptText.beanArchivePreviousHint), findsOneWidget);
    await save(tester);

    final saved = savedData(store);
    final novo = beanById(saved, 'novo')!;
    expect(novo.previousBeanId, 'b1');
    expect(novo.name, 'Mantiqueira');
    expect(novo.roastLevel, RoastLevel.medium);
    expect(novo.packNotes, ['chocolate']);
    expect(novo.openedDate, isNull);
    expect(novo.notes, isNull);
    expect(beanById(saved, 'b1')!.archived, isTrue);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('desligado, o anterior continua aberto', (tester) async {
    final store = storeWith(packData());
    await open(tester, Routes.newPackOf('b1'), store: store);

    await tester.scrollUntilVisible(
      find.text(ptText.beanArchivePrevious),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final archive = find.widgetWithText(
      SwitchListTile,
      ptText.beanArchivePrevious,
    );
    await tester.ensureVisible(archive);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: archive, matching: find.byType(Switch)),
    );
    await tester.pumpAndSettle();
    await save(tester);

    final saved = savedData(store);
    expect(beanById(saved, 'novo')!.previousBeanId, 'b1');
    expect(beanById(saved, 'b1')!.archived, isFalse);
  });

  testWidgets('dos arquivados: sem o interruptor, o anterior já está '
      'arquivado', (tester) async {
    final store = storeWith(packData());
    await open(tester, Routes.archivedBeans, store: store);

    await tester.tap(find.byTooltip(ptText.beanNewPack));
    await tester.pumpAndSettle();

    expect(
      find.text(ptText.beanNewPackTitle('Bourbon Amarelo')),
      findsOneWidget,
    );
    // Sem data de abertura, vale a do cadastro.
    final b4 = beanById(packData(), 'b4')!;
    expect(
      find.text(
        ptText.beanNewPackCopied(formatDayMonth(ptText, packOpenedOn(b4))),
      ),
      findsOneWidget,
    );
    expect(find.text(ptText.beanArchivePrevious), findsNothing);
    await save(tester);

    final saved = savedData(store);
    expect(beanById(saved, 'novo')!.previousBeanId, 'b4');
    expect(beanById(saved, 'novo')!.archived, isFalse);
    expect(beanById(saved, 'b4')!.archived, isTrue);
  });

  testWidgets('fechar volta ao grão de onde veio', (tester) async {
    await open(tester, Routes.newPackOf('b1'));

    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();

    expect(find.byType(BeanDetailPane), findsOneWidget);
    expect(find.text('Doce, chocolate ao leite.'), findsOneWidget);
  });

  testWidgets('um pacote anterior que não existe: um grão novo comum', (
    tester,
  ) async {
    await open(tester, Routes.newPackOf('nada'));

    expect(find.text(ptText.beanNew), findsOneWidget);
    expect(find.text(ptText.beanArchivePrevious), findsNothing);
    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();
    expect(find.byType(BeansPage), findsOneWidget);
  });

  testWidgets('em inglês', (tester) async {
    await open(tester, Routes.newPackOf('b1'), locales: const [english]);

    expect(find.text('New pack of Mantiqueira Catuaí Amarelo'), findsOneWidget);
    expect(
      find.text(
        'Copied from the previous pack (opened 11/25): roaster, name, '
        'origin, process, roast, pack notes and weight. The dates are left '
        'empty.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Archive the previous pack'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Its brews stay saved.'), findsOneWidget);
  });
}
