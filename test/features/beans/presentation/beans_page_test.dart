import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/freshness_dot.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openBeans(
  WidgetTester tester, {
  LocalStore? store,
  Size size = compactSize,
  String? location,
  List<Locale> locales = const [portuguese],
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(beansData()),
  size: size,
  location: location,
  locales: locales,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

/// Os estados dos pontos do frescor na tela, de cima para baixo.
List<Freshness> dots(WidgetTester tester) => [
  for (final dot in tester.widgetList<FreshnessDot>(find.byType(FreshnessDot)))
    dot.freshness,
];

void main() {
  testWidgets('o pacote fechado depois do auge: o selo pela abertura (#112)', (
    tester,
  ) async {
    // Torrado há 36 dias (23/10) e aberto hoje, como o Acauã.
    final data = updateBean(
      beansData(),
      'b1',
      (b) => b.copyWith(
        roastDate: DateTime(2026, 10, 23),
        openedDate: DateTime(2026, 11, 28),
      ),
    );
    await openBeans(tester, store: storeWith(data));

    expect(
      find.textContaining(ptText.labelDays(36), findRichText: true),
      findsOneWidget,
    );
    expect(dots(tester), isNot(contains(Freshness.past)));
    expect(
      dots(tester).where((f) => f == Freshness.openedRecently),
      hasLength(2),
    );
  });

  group('no celular', () {
    testWidgets('a tela inicial lista os grãos abertos, o mais usado no topo', (
      tester,
    ) async {
      await openBeans(tester);

      final names = [
        'Cerrado Mineiro',
        'Mantiqueira Catuaí Amarelo',
        'Sítio Exemplo',
      ];
      final tops = [for (final n in names) tester.getTopLeft(find.text(n)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('Bourbon Amarelo'), findsNothing);
      expect(
        find.textContaining(ptText.labelDays(8), findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining(ptText.labelDays(15), findRichText: true),
        findsOneWidget,
      );
      // Sem data de torra, a idade vem da abertura (#30).
      expect(
        find.textContaining(ptText.labelOpened(2), findRichText: true),
        findsOneWidget,
      );
      // Sem rodapé nem estrela: nenhum tem referência (v1.0.1).
      expect(find.text('★'), findsNothing);
      // O ponto do frescor (#31): torrados há 8 e 15 dias, aberto há 2.
      expect(dots(tester), [
        Freshness.peak,
        Freshness.peak,
        Freshness.openedRecently,
      ]);
    });

    testWidgets('tocar num grão abre o detalhe', (tester) async {
      await openBeans(tester);

      await tester.tap(find.text('Mantiqueira Catuaí Amarelo'));
      await tester.pumpAndSettle();

      expect(find.byType(BeanDetailPane), findsOneWidget);
      expect(find.byType(BeansPage), findsNothing);
      expect(find.text('Sul de Minas'), findsOneWidget);
    });

    testWidgets('sem grãos: o convite abre o formulário', (tester) async {
      await openBeans(tester, store: MemoryLocalStore());

      expect(find.text(ptText.beansEmptyTitle), findsOneWidget);
      expect(find.byType(BarAction), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, ptText.beanNew));
      await tester.pumpAndSettle();
      expect(find.text(ptText.beanRoasterLabel), findsOneWidget);
    });

    testWidgets('o botão flutuante abre o formulário, por cima das abas', (
      tester,
    ) async {
      await openBeans(tester);

      await tester.tap(find.byType(BarAction));
      await tester.pumpAndSettle();

      expect(find.text(ptText.beanRoasterLabel), findsOneWidget);
      expect(find.byType(BarPill), findsNothing);
    });

    testWidgets('o ícone de caixa abre os arquivados', (tester) async {
      await openBeans(tester);

      await tester.tap(find.byTooltip(ptText.beansArchivedTitle));
      await tester.pumpAndSettle();

      expect(find.text('Bourbon Amarelo'), findsOneWidget);
    });

    testWidgets('em inglês', (tester) async {
      await openBeans(tester, locales: const [english]);

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text(enText.beansTitle),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(enText.labelDays(8), findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('em tela larga', () {
    testWidgets('sem escolha, abre o primeiro da lista ao lado', (
      tester,
    ) async {
      await openBeans(tester, size: expandedSize);

      expect(find.byType(BeanDetailPane), findsOneWidget);
      // O nome aparece no cartão e no detalhe.
      expect(find.text('Cerrado Mineiro'), findsNWidgets(2));
    });

    testWidgets(
      'tocar em outro grão troca o detalhe, e o cartão fica marcado',
      (tester) async {
        await openBeans(tester, size: expandedSize);

        await tester.tap(find.text('Mantiqueira Catuaí Amarelo'));
        await tester.pumpAndSettle();

        expect(find.text('Mantiqueira Catuaí Amarelo'), findsNWidgets(2));
        final card = tester.widget<BeanCard>(
          find.ancestor(
            of: find.text('Mantiqueira Catuaí Amarelo').first,
            matching: find.byType(BeanCard),
          ),
        );
        expect(card.selected, isTrue);
        // Sem seta de voltar: a lista está ao lado.
        expect(find.byType(BackButton), findsNothing);
      },
    );

    testWidgets('sem grãos, nada ao lado', (tester) async {
      await openBeans(
        tester,
        store: MemoryLocalStore(),
        size: expandedSize,
        location: Routes.home,
      );

      expect(find.byType(BeanDetailPane), findsNothing);
      expect(find.text(ptText.beansEmptyTitle), findsOneWidget);
    });
  });
}
