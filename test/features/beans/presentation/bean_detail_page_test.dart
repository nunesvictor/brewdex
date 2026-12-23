import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bag_left_card.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/bean_form_page.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/freshness_chip.dart';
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
    expect(find.text('Natural'), findsOneWidget);
    expect(find.text('Sul de Minas · Natural'), findsNothing);
  });

  testWidgets('mostra os dados do grão', (tester) async {
    await openBean(tester, 'b1');

    expect(find.text('TORREFAÇÃO EXEMPLO'), findsOneWidget);
    expect(find.text('Mantiqueira Catuaí Amarelo'), findsOneWidget);
    expect(find.text('Sul de Minas · Natural'), findsOneWidget);
    expect(find.text('Torrado em 20/11/2026 · há 8 dias'), findsOneWidget);
    expect(find.text('Aberto em 25/11/2026 · há 3 dias'), findsOneWidget);
    // Com as duas datas, o frescor vem da torra.
    expect(find.text(ptText.freshPeak.toUpperCase()), findsOneWidget);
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
    expect(find.textContaining('Torrado em'), findsNothing);
    expect(find.text('Aberto em 26/11/2026 · há 2 dias'), findsOneWidget);
    expect(find.text(ptText.freshOpenedRecently.toUpperCase()), findsOneWidget);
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
    expect(find.text('Sul de Minas · Natural'), findsOneWidget);
  });

  testWidgets('a variedade igual ao nome não se repete', (tester) async {
    final data = updateBean(
      beansData(),
      'b1',
      (b) => b.copyWith(name: 'Catucaí', variety: 'catucaí'),
    );
    await openBean(tester, 'b1', store: storeWith(data));

    expect(find.text('Catucaí'), findsOneWidget);
    expect(find.text('Sul de Minas · Natural'), findsOneWidget);
  });

  testWidgets('grão arquivado: o menu só tem o novo pacote (#106)', (
    tester,
  ) async {
    await openBean(tester, 'b4');

    expect(find.text('Bourbon Amarelo'), findsOneWidget);
    expect(find.byType(FreshnessChip), findsNothing);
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

    expect(find.text('Roasted on 11/20/2026 · 8 days ago'), findsOneWidget);
    expect(find.text(enText.shotsTitle.toUpperCase()), findsOneWidget);
  });
}
