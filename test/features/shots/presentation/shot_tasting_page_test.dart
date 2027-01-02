import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/stamp.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/tasting/domain/balance.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/balance_slider.dart';
import 'package:brewdex/features/tasting/presentation/dial_in_tip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

Future<void> openTasting(
  WidgetTester tester, {
  MemoryLocalStore? store,
  String location = '/beans/b1/shots/s1/taste',
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) => pumpFullApp(
  tester,
  store: store ?? storeWith(shotsData()),
  location: location,
  locales: locales,
  size: size,
  overrides: [
    clockProvider.overrideWithValue(() => today),
    alertNotificationsProvider.overrideWithValue(
      notifications = TapNotifications(),
    ),
  ],
);

/// Anota os lembretes cancelados e guarda quem atende os toques (#232).
class TapNotifications extends AlertNotifications {
  final cancelled = <String>[];
  void Function(String route)? onTap;

  @override
  Future<void> cancelTaste(String shotId) async => cancelled.add(shotId);

  @override
  Future<void> listenTaps(void Function(String route) onTap) async =>
      this.onTap = onTap;
}

TapNotifications notifications = TapNotifications();

/// [shotsData] com a s1 mudada por [change].
BrewData withS1(Shot Function(Shot) change) {
  final base = shotsData();
  return base.copyWith(
    shots: [
      for (final s in base.shots)
        if (s.id == 's1') change(s) else s,
    ],
  );
}

/// O texto do carimbo.
String stampShown(WidgetTester tester) =>
    tester.widget<Stamp>(find.byType(Stamp)).text;

/// O ponto do equilíbrio marcado.
Balance? balanceShown(WidgetTester tester) =>
    tester.widget<BalanceSlider>(find.byType(BalanceSlider)).value;

/// Toca no ponto [index] (0 a 4) do deslizador.
Future<void> tapBalance(WidgetTester tester, int index) async {
  final slider = find.byType(BalanceSlider);
  await tester.ensureVisible(slider);
  await tester.pumpAndSettle();
  final box = tester.getRect(slider);
  await tester.tapAt(
    Offset(box.left + 15 + (box.width - 30) * index / 4, box.top + 20),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abre com a avaliação que a extração já tem (#88, #144)', (
    tester,
  ) async {
    await openTasting(tester);

    expect(find.text(ptText.tastingHowWasIt), findsOneWidget);
    // Qual xícara: quando e a receita.
    expect(find.text('HOJE, 09:05 · 18,0 G → 36,0 G · 28 S'), findsOneWidget);
    // 28 s e 1:2,0 no normal: no alvo.
    expect(stampShown(tester), ptText.stampOnTarget);
    expect(
      tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.star).at(3),
      ),
      isA<IconButton>().having((b) => b.isSelected, 'escolhida', isTrue),
    );
    // O comentário é do preparo agora (#142).
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('tocar na estrela escolhida tira a nota; o comentário fica', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openTasting(tester, store: store);

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(4)));
    await tester.pump();
    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();

    final shot = shotById(savedData(store), 's1')!;
    expect(shot.rating, isNull);
    expect(shot.notes, 'Doce, um pouco ácido no fim');
    // O preparo não muda.
    expect(shot.doseGrams, 18);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('o equilíbrio grava a acidez e o amargor; a dica aparece', (
    tester,
  ) async {
    final store = storeWith(
      withS1(
        (s) => s.copyWith(
          timeSeconds: 22,
          acidity: null,
          bitterness: null,
          flavors: [],
        ),
      ),
    );
    await openTasting(tester, store: store);

    // Rápido (22 s), e ainda sem equilíbrio nem dica.
    expect(stampShown(tester), ptText.stampFast);
    expect(tester.widget<Stamp>(find.byType(Stamp)).warning, isTrue);
    expect(balanceShown(tester), isNull);
    expect(find.byType(DialInTipBox), findsNothing);

    await tapBalance(tester, 0);
    expect(balanceShown(tester), Balance.verySour);
    // Ácido e rápido: a dica da próxima já aparece (#78).
    expect(find.byType(DialInTipBox), findsOneWidget);
    expect(
      find.textContaining(ptText.dialInGrindFinerEspresso('25–32 s')),
      findsOneWidget,
    );

    // Arrastar o grão até o amargo.
    final slider = tester.getRect(find.byType(BalanceSlider));
    await tester.dragFrom(
      Offset(slider.left + 15, slider.top + 20),
      Offset(slider.width * .75, 0),
    );
    await tester.pumpAndSettle();
    expect(balanceShown(tester), Balance.bitter);

    // No leitor de tela, um passo para cada lado.
    final semantics = tester.ensureSemantics();
    final node = find.semantics.byLabel(ptText.balanceTitle);
    tester.semantics.increase(node);
    await tester.pump();
    expect(balanceShown(tester), Balance.veryBitter);
    tester.semantics.decrease(node);
    await tester.pump();
    semantics.dispose();

    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();
    final shot = shotById(savedData(store), 's1')!;
    expect(
      (shot.acidity, shot.bitterness),
      (TasteLevel.low, TasteLevel.medium),
    );
  });

  testWidgets('doçura e corpo em três palavras; tocar de novo tira', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openTasting(tester, store: store);

    await tapOn(tester, find.text(ptText.tasteBodyFull));
    await tapOn(tester, find.text(ptText.tasteLevelHigh));
    await tapOn(tester, find.text(ptText.tasteLevelHigh));
    await tapOn(tester, find.text(ptText.actionSave));

    final shot = shotById(savedData(store), 's1')!;
    expect(shot.body, TasteLevel.high);
    expect(shot.sweetness, isNull);
  });

  testWidgets('as notas do pacote já aparecem para tocar', (tester) async {
    final base = withS1((s) => s.copyWith(flavors: ['cocoa']));
    final store = storeWith(
      base.copyWith(
        beans: [
          for (final b in base.beans)
            if (b.id == 'b1') b.copyWith(packNotes: ['caramel']) else b,
        ],
      ),
    );
    await openTasting(tester, store: store);

    await tapOn(tester, find.text(ptText.flavorCaramel));
    await tapOn(tester, find.text(ptText.flavorCocoa));
    // A roda mostra as notas do pacote no alto.
    await tapOn(tester, find.text(ptText.flavorWheelOpen));
    expect(
      find.text(ptText.flavorWheelFromPack(ptText.flavorCaramel)),
      findsOneWidget,
    );
    await tapOn(tester, find.text(ptText.flavorHoney));
    await tapOn(tester, find.text(ptText.flavorsDone));
    await tapOn(tester, find.text(ptText.actionSave));

    expect(shotById(savedData(store), 's1')!.flavors, ['caramel', 'honey']);
  });

  testWidgets('com leite: sem equilíbrio e sem dica, e diz por quê', (
    tester,
  ) async {
    await openTasting(
      tester,
      store: storeWith(
        withS1((s) => s.copyWith(drink: Drink.cappuccino, timeSeconds: null)),
      ),
    );

    expect(find.byType(BalanceSlider), findsNothing);
    expect(
      find.text(ptText.balanceHidden(ptText.drinkCappuccino)),
      findsOneWidget,
    );
    // Sem tempo, sem carimbo.
    expect(find.byType(Stamp), findsNothing);
  });

  testWidgets('a nota de uma sem avaliação; o cartão deixa de pedir', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await openTasting(
      tester,
      store: store,
      location: Routes.tasteShot('b1', 's2'),
    );

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(3)));
    await tester.pump();
    await tester.tap(find.text(ptText.actionSave));
    await tester.pumpAndSettle();

    expect(shotById(savedData(store), 's2')!.rating, 3);
    expect(find.text('${ptText.shotTaste} →'), findsOneWidget);
  });

  testWidgets('voltar e "Depois" não salvam', (tester) async {
    final store = storeWith(shotsData());
    await openTasting(tester, store: store);

    await tester.tap(find.byTooltip(ptText.shotRatingLabel(2)));
    await tester.pump();
    await tester.tap(find.byTooltip(ptText.actionClose));
    await tester.pumpAndSettle();
    expect(find.byType(BeanDetailPane), findsOneWidget);

    await openTasting(tester, store: store);
    await tester.tap(find.text(ptText.tastingLater));
    await tester.pumpAndSettle();

    expect(store.writes, 0);
    expect(find.byType(BeanDetailPane), findsOneWidget);
  });

  testWidgets('extração de outro grão, ou que não existe', (tester) async {
    await openTasting(tester, location: Routes.tasteShot('b2', 's1'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);

    await openTasting(tester, location: Routes.tasteShot('b1', 'nada'));
    expect(find.text(ptText.shotNotFound), findsOneWidget);
  });

  testWidgets('em inglês e na tela larga', (tester) async {
    await openTasting(tester, locales: const [english], size: expandedSize);

    expect(find.text('How was it?'), findsOneWidget);
    expect(find.text(enText.balanceEvenShort), findsOneWidget);
    expect(find.text(enText.flavorWheelOpen), findsOneWidget);
  });

  test('os cinco pontos do equilíbrio têm nome', () {
    for (final l10n in [ptText, enText]) {
      for (final balance in Balance.values) {
        expect(balanceLabel(l10n, balance), isNotEmpty);
      }
    }
  });

  group('o lembrete de avaliar (#232)', () {
    testWidgets('avaliar cancela o lembrete', (tester) async {
      await openTasting(tester);
      await tester.tap(find.byTooltip(ptText.shotRatingLabel(5)));
      await tester.pump();
      await tapOn(tester, find.text(ptText.actionSave));
      expect(notifications.cancelled, ['s1']);
    });

    testWidgets('fechar sem avaliar não cancela', (tester) async {
      await openTasting(tester);
      await tester.tap(find.text(ptText.tastingLater));
      await tester.pumpAndSettle();
      expect(notifications.cancelled, isEmpty);
    });

    testWidgets('tocar na notificação abre a avaliação', (tester) async {
      await openTasting(tester, location: Routes.home);
      expect(find.byType(ShotTastingPage), findsNothing);
      notifications.onTap!(Routes.tasteShot('b1', 's1'));
      await tester.pumpAndSettle();
      expect(find.byType(ShotTastingPage), findsOneWidget);
      // Fechar volta ao grão, como vindo de dentro do app.
      await tester.tap(find.text(ptText.tastingLater));
      await tester.pumpAndSettle();
      expect(find.byType(BeanDetailPane), findsOneWidget);
    });
  });
}
