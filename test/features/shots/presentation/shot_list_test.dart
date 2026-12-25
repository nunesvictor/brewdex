import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_form_page.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openBean(
  WidgetTester tester,
  String id, {
  LocalStore? store,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(shotsData()),
  location: Routes.bean(id),
  locales: locales,
  size: size,
  overrides: [clockProvider.overrideWithValue(() => today)],
);

Future<void> openMenu(WidgetTester tester, int index) async {
  await tester.tap(find.byTooltip(ptText.shotActions).at(index));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('as extrações do grão, da mais recente para a mais antiga', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openBean(tester, 'b1');

    final recipes = [
      '18,0 g → 36,0 g · 28 s',
      '18,5 g → 38,0 g · 24 s',
      '18,0 g → 34,0 g · 33 s',
    ];
    final tops = [for (final r in recipes) tester.getTopLeft(find.text(r)).dy];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(find.text(ptText.beanShotCount(3)), findsOneWidget);
    // Proporção, o que mudou em relação à referência (s2, que não repete
    // o preparo), quando, nota e comentário (#87).
    expect(find.text('1:2,0'), findsOneWidget);
    expect(
      find.textContaining('Kingrinder K6 · Regulagem 12 · 93 °C'),
      findsOneWidget,
    );
    expect(find.text('Comandante'), findsNothing);
    expect(find.textContaining('Sem moedor · Regulagem 11'), findsOneWidget);
    // Quando e o preparo na mesma linha (#147).
    expect(find.textContaining('hoje, 09:05'), findsOneWidget);
    expect(find.textContaining('ontem, 09:10'), findsOneWidget);
    expect(find.bySemanticsLabel(ptText.shotRatingLabel(4)), findsOneWidget);
    // As duas sem avaliação pedem a avaliação (#88): "Avaliar →".
    expect(find.text('${ptText.shotTaste} →'), findsNWidgets(2));
    expect(find.text('Doce, um pouco ácido no fim'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('avaliada sem nota: "sem nota"; Avaliar abre a avaliação', (
    tester,
  ) async {
    final data = shotsData();
    final store = storeWith(
      data.copyWith(
        shots: [
          for (final shot in data.shots)
            if (shot.id == 's2') shot.copyWith(body: TasteLevel.low) else shot,
        ],
      ),
    );
    await openBean(tester, 'b1', store: store);

    expect(find.text(ptText.shotNoRating), findsOneWidget);
    expect(find.text('${ptText.shotTaste} →'), findsOneWidget);
    await tester.ensureVisible(find.text('${ptText.shotTaste} →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${ptText.shotTaste} →'));
    await tester.pumpAndSettle();
    expect(find.byType(ShotTastingPage), findsOneWidget);
  });

  testWidgets('extração sem moedor nem regulagem: só a receita', (
    tester,
  ) async {
    final data = shotsData();
    final bare = data.copyWith(
      shots: [data.shots.last.copyWith(grinderId: null, grindSetting: null)],
    );
    await openBean(tester, 'b1', store: storeWith(bare));

    expect(find.text('18,0 g → 34,0 g · 33 s'), findsOneWidget);
    expect(find.textContaining('Regulagem'), findsNothing);
  });

  testWidgets('grão sem extrações: um convite', (tester) async {
    await openBean(tester, 'b2');

    expect(find.text(ptText.shotsEmptyTitle), findsOneWidget);
    expect(find.text(ptText.shotsEmptyBody), findsOneWidget);
  });

  testWidgets('o botão flutuante abre a nova extração', (tester) async {
    await openBean(tester, 'b2');

    await tester.tap(find.widgetWithText(BarAction, ptText.shotNew));
    await tester.pumpAndSettle();
    // Pergunta o método (#63); desistir não abre nada.
    expect(find.text(ptText.methodPourOverHint), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(ShotFormPage), findsNothing);

    await tester.tap(find.widgetWithText(BarAction, ptText.shotNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ptText.methodEspresso));
    await tester.pumpAndSettle();

    expect(find.byType(ShotFormPage), findsOneWidget);
    expect(find.text(ptText.shotNew), findsOneWidget);
  });

  testWidgets('Editar preparo abre a extração no formulário', (tester) async {
    await openBean(tester, 'b1');
    await openMenu(tester, 0);
    await tester.tap(find.text(ptText.shotEditBrew));
    await tester.pumpAndSettle();

    expect(find.text(ptText.shotEditTitle), findsOneWidget);
    // O comentário é da avaliação, não do preparo (#88).
    expect(
      find.widgetWithText(TextField, 'Doce, um pouco ácido no fim'),
      findsNothing,
    );
  });

  testWidgets('Apagar pede confirmação; cancelar não apaga', (tester) async {
    final store = storeWith(shotsData());
    await openBean(tester, 'b1', store: store);

    await openMenu(tester, 0);
    await tester.tap(find.text(ptText.actionDelete));
    await tester.pumpAndSettle();
    expect(find.text(ptText.shotDeleteTitle), findsOneWidget);
    // Numa folha, com o aviso e o botão na cor de alerta (v1.0.1).
    expect(find.text(ptText.shotDeleteBody), findsOneWidget);
    await tester.tap(find.text(ptText.actionCancel));
    await tester.pumpAndSettle();
    expect(store.writes, 0);

    await openMenu(tester, 0);
    await tester.tap(find.text(ptText.actionDelete));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, ptText.actionDelete));
    await tester.pumpAndSettle();

    expect(find.text('18,0 g → 36,0 g · 28 s'), findsNothing);
    expect(shotById(savedData(store), 's1'), isNull);
  });

  testWidgets('grão arquivado: sem nova extração', (tester) async {
    final data = shotsData();
    final archived = data.copyWith(
      beans: [data.beans.first.copyWith(archived: true)],
    );
    await openBean(tester, 'b1', store: storeWith(archived));

    expect(find.byType(BarAction), findsNothing);
  });

  testWidgets('em tela larga e em inglês', (tester) async {
    await openBean(tester, 'b1', locales: const [english], size: expandedSize);

    expect(find.text('18.0 g → 36.0 g · 28 s'), findsOneWidget);
    expect(
      find.textContaining('Kingrinder K6 · Grind 12 · 93 °C'),
      findsOneWidget,
    );
    expect(find.textContaining('today, 09:05'), findsOneWidget);
  });
}
