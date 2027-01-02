import 'dart:ui' show PictureRecorder;

import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/chime.dart';
import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/live_activity.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_form_page.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/shots/presentation/shot_timer_page.dart';
import 'package:brewdex/features/shots/presentation/timer_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';
import '../../../helpers/recipe.dart';

/// O relógio do teste: anda quando o teste manda ([wait]).
DateTime now = today;

/// O aviso sonoro do guia (#189), contando em vez de tocar.
class FakeChime extends Chime {
  int prepared = 0;
  int played = 0;

  @override
  Future<void> prepare() async => prepared++;

  @override
  void play() => played++;
}

FakeChime chime = FakeChime();

/// As notificações do app do iPhone (#204), anotadas. [active] como no
/// aparelho; falso, como no PWA.
class FakeNotifications extends AlertNotifications {
  FakeNotifications({this.isActive = false});

  final bool isActive;
  final scheduled = <(DateTime, List<AlertNotification>)>[];
  int cancelled = 0;

  @override
  bool get active => isActive;

  @override
  Future<void> schedule(DateTime start, List<AlertNotification> alerts) async =>
      scheduled.add((start, alerts));

  @override
  Future<void> cancel() async => cancelled++;

  /// Os lembretes de avaliar (#232): a extração, a hora, o título e a rota.
  final reminders = <(String, DateTime, String, String)>[];

  @override
  Future<void> remindTaste(
    String shotId, {
    required DateTime at,
    required String title,
    required String body,
    required String route,
  }) async => reminders.add((shotId, at, title, route));

  @override
  Future<void> listenTaps(void Function(String route) onTap) async {}
}

FakeNotifications notifications = FakeNotifications();

/// A Live Activity (#205), anotada: o que abriu, as etapas e o fim.
class FakeLiveActivity extends LiveActivity {
  final calls = <Object>[];

  @override
  Future<void> start(LiveBrew brew) async => calls.add(brew);

  @override
  Future<void> update(int current) async => calls.add(current);

  @override
  Future<void> end() async => calls.add('end');

  @override
  Future<void> restart(DateTime startedAt) async =>
      calls.add(('restart', startedAt));

  /// Quem atende os botões da atividade (#223), como o cronômetro deixou.
  LiveAction? onAction;
  int listened = 0;

  @override
  void listen(LiveAction? onAction) {
    listened++;
    this.onAction = onAction;
  }
}

FakeLiveActivity live = FakeLiveActivity();

Future<MemoryLocalStore> open(
  WidgetTester tester,
  String location, {
  List<Locale> locales = const [portuguese],
  BrewData? data,
  bool native = false,
  Size size = compactSize,
}) async {
  now = today;
  chime = FakeChime();
  notifications = FakeNotifications(isActive: native);
  live = FakeLiveActivity();
  final store = storeWith(data ?? shotsData());
  await pumpFullApp(
    tester,
    store: store,
    location: location,
    locales: locales,
    size: size,
    overrides: [
      clockProvider.overrideWithValue(() => now),
      newIdProvider.overrideWithValue(() => 'novo'),
      chimeProvider.overrideWithValue(chime),
      alertNotificationsProvider.overrideWithValue(notifications),
      liveActivityProvider.overrideWithValue(live),
    ],
  );
  return store;
}

/// Passa [seconds] no relógio e deixa o cronômetro redesenhar.
Future<void> wait(WidgetTester tester, int seconds) async {
  now = now.add(Duration(seconds: seconds));
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// O número grande do cronômetro.
Finder timeShown(String text) => find.textContaining(text, findRichText: true);

/// O dial do rendimento na folha "Quanto saiu?".
/// A régua do rendimento na folha do fim (v1.0.1).
NumberRuler yieldDial(WidgetTester tester) => tester.widget<NumberRuler>(
  find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(NumberRuler),
  ),
);

/// O rendimento na régua, como o leitor de tela diz.
String yieldOf(WidgetTester tester) =>
    yieldDial(tester).format(yieldDial(tester).value);

void main() {
  testWidgets('espresso: começa, recomeça, para e salva para avaliar', (
    tester,
  ) async {
    final store = await open(tester, Routes.newShot('b1'));

    await tapText(tester, ptText.shotStart);
    expect(find.byType(ShotTimerPage), findsOneWidget);
    expect(find.text('KINGRINDER K6'), findsNothing);
    expect(find.text(ptText.timerReady.toUpperCase()), findsOneWidget);
    expect(timeShown('0 s · ${ptText.timerTarget('25–32')}'), findsOneWidget);
    expect(
      find.text(
        ptText.timerReadyHint(
          '${ptText.timerBasket('18')}, '
          '${ptText.timerGrind('Kingrinder K6', '12')}',
        ),
      ),
      findsOneWidget,
    );

    // Contando: o tempo vem do relógio, não de tiques somados.
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 12);
    expect(find.text(ptText.timerRunning.toUpperCase()), findsOneWidget);
    expect(timeShown('12 s'), findsOneWidget);
    expect(find.text(ptText.timerRunningHint('36')), findsOneWidget);

    // Recomeçar zera, sem sair.
    await tester.tap(find.text(ptText.timerRestart));
    await tester.pump();
    expect(timeShown('0 s'), findsOneWidget);
    expect(find.text(ptText.timerReady.toUpperCase()), findsOneWidget);

    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 20);
    await tapText(tester, ptText.timerStop);
    expect(find.text(ptText.timerYieldTitle), findsOneWidget);
    expect(
      find.text(ptText.timerYieldKicker('20', '18').toUpperCase()),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(ptText.stampFast), findsOneWidget);
    expect(find.textContaining('1:2,0 · '), findsOneWidget);
    expect(yieldOf(tester), '36,0');

    // Girar o rendimento: a proporção acompanha; nunca abaixo de zero.
    for (var i = 0; i < 5; i++) {
      yieldDial(tester).onStep!(1);
      await tester.pump();
    }
    expect(yieldOf(tester), '36,5');
    expect(find.text('36,5 g', findRichText: true), findsOneWidget);
    // O − e o + andam 0,1 g.
    await tester.tap(find.byTooltip(ptText.stepMore));
    await tester.pump();
    await tester.tap(find.byTooltip(ptText.stepLess));
    await tester.pump();
    expect(yieldOf(tester), '36,5');
    // A faixa do estilo normal (1:1,8 a 1:2,5) com 18 g, em dourado.
    expect(yieldDial(tester).band, (min: 18 * 1.8, max: 18 * 2.5));

    // Fechar a folha não perde nada: o Salvar a abre de novo.
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text(ptText.timerStopped.toUpperCase()), findsOneWidget);
    expect(find.text(ptText.timerYieldTitle), findsNothing);
    await tapText(tester, ptText.actionSave);
    expect(yieldOf(tester), '36,0');

    await tapText(tester, ptText.timerSaveAndTaste);
    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.timeSeconds, 20);
    expect(shot.yieldGrams, 36);
    expect(find.byType(ShotTastingPage), findsOneWidget);
    // Avaliando agora, sem lembrete (#232).
    expect(notifications.reminders, isEmpty);
    // O espresso não tem guia: sem som (#189).
    expect((chime.prepared, chime.played), (0, 0));
  });

  testWidgets('"Salvar, avalio depois" volta ao grão com o aviso', (
    tester,
  ) async {
    final store = await open(tester, Routes.newShot('b1'));

    await tapText(tester, ptText.shotStart);
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 40);
    await tapText(tester, ptText.timerStop);
    expect(find.bySemanticsLabel(ptText.stampSlow), findsOneWidget);
    for (var i = 0; i < 400; i++) {
      yieldDial(tester).onStep!(-1);
    }
    await tester.pump();
    expect(yieldOf(tester), '0,0');
    yieldDial(tester).onStep!(1);
    await tester.pump();
    await tapText(tester, ptText.timerSaveTasteLater);

    expect(shotById(savedData(store), 'novo')!.timeSeconds, 40);
    expect(find.byType(BeanDetailPane), findsOneWidget);
    expect(find.text(ptText.shotSavedTasteLater), findsOneWidget);
    // Avaliar depois: o lembrete chega 5 minutos depois de salvar (#232).
    final (id, at, title, route) = notifications.reminders.single;
    expect(id, 'novo');
    expect(at, now.add(const Duration(minutes: 5)));
    expect(title, ptText.tasteReminderTitle('espresso'));
    expect(route, Routes.tasteShot('b1', 'novo'));
  });

  testWidgets('o ✕ volta à receita sem salvar, mesmo contando', (tester) async {
    final store = await open(tester, Routes.newShot('b1'));

    await tapText(tester, ptText.shotStart);
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 5);
    await tester.tap(find.byTooltip(ptText.actionClose).last);
    await tester.pumpAndSettle();

    expect(find.byType(ShotTimerPage), findsNothing);
    expect(find.byType(ShotFormPage), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets('sem a receita, não começa: os erros aparecem', (tester) async {
    await open(tester, Routes.newShot('b2'));

    await tapText(tester, ptText.shotStart);

    expect(find.byType(ShotTimerPage), findsNothing);
    expect(find.text(ptText.shotDoseError), findsOneWidget);
    expect(find.text(ptText.shotTimeError), findsNothing);
    // Ir e voltar do "sem cronômetro" limpa os erros.
    await untimed(tester);
    await tapText(tester, ptText.shotTimeInstead);
    expect(find.text(ptText.shotDoseError), findsNothing);
    expect(find.text(ptText.shotStart), findsOneWidget);
  });

  testWidgets('coado: em minutos, a jarra enche; "Parar" só grava o tempo', (
    tester,
  ) async {
    final store = await open(
      tester,
      Routes.newShot('b2', method: BrewMethod.pourOver),
    );
    await setRecipe(tester, ptText.pourOverDoseLabel, '15');
    await setRecipe(tester, ptText.pourOverWaterLabel, '250');

    await tapText(tester, ptText.guideStartWith);
    expect(
      timeShown('0:00 · ${ptText.timerTarget('2:30–4:00')}'),
      findsOneWidget,
    );
    // A primeira vez do coado (#145): as etapas de antes, e a floração
    // com o dobro do pó, a do "Começar".
    expect(find.text(ptText.guideBefore.toUpperCase()), findsOneWidget);
    expect(find.text(ptText.guideRinseFilter), findsOneWidget);
    expect(find.text(ptText.guideBloom('30')), findsOneWidget);
    expect(find.text(ptText.timerPourOverHint('15', '250')), findsNothing);
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 40);
    expect(find.text(ptText.guideNow(5, 6).toUpperCase()), findsOneWidget);
    expect(find.text(ptText.guidePourCircles('250')), findsOneWidget);
    expect(
      find.text(ptText.guideNext('1:30', ptText.guideDrain)),
      findsOneWidget,
    );
    // Com o guia, o "Começar" prepara o som, e cada troca de etapa toca a
    // colher uma vez (#189).
    expect((chime.prepared, chime.played), (1, 1));
    await wait(tester, 160);
    expect(find.text(ptText.guideNow(6, 6).toUpperCase()), findsOneWidget);
    expect(chime.played, 2);
    expect(find.text(ptText.guideDrainHint('2:30–4:00')), findsOneWidget);
    expect(
      find.text(ptText.timerPourOverRunning.toUpperCase()),
      findsOneWidget,
    );
    expect(timeShown('3:20'), findsOneWidget);

    await tapText(tester, ptText.timerStop);
    expect(find.text(ptText.timerPourOverDone), findsOneWidget);
    // Parado, não toca mais.
    await wait(tester, 300);
    expect(chime.played, 2);
    expect(
      find.text(ptText.timerPourOverKicker('3:20', '15', '250').toUpperCase()),
      findsOneWidget,
    );
    expect(find.byType(NumberRuler), findsNothing);
    await tapText(tester, ptText.timerSaveTasteLater);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.method, BrewMethod.pourOver);
    expect((shot.timeSeconds, shot.yieldGrams), (200, 250));
  });

  testWidgets('prensa: 1:15, infusão de 4 a 5 min, o mesmo cronômetro', (
    tester,
  ) async {
    final store = await open(
      tester,
      Routes.newShot('b2', method: BrewMethod.frenchPress),
    );
    expect(find.text(ptText.frenchPressNew), findsOneWidget);
    await setRecipe(tester, ptText.pourOverDoseLabel, '30');
    // O ponto de partida é 1:15, e não 1:16.
    expect(find.text(ptText.frenchPressSuggestion('450')), findsOneWidget);
    expect(find.text(ptText.frenchPressSuggestionHint), findsOneWidget);
    await tapOn(tester, find.text(ptText.pourOverUseSuggestion('450')));

    await tapText(tester, ptText.guideStartWith);
    expect(
      timeShown('0:00 · ${ptText.timerTarget('4:00–5:00')}'),
      findsOneWidget,
    );
    expect(find.text(ptText.guidePourAll('450')), findsOneWidget);
    await tester.tap(find.text(ptText.timerStart));
    await wait(tester, 50);
    expect(find.text(ptText.guideSteep('4:00')), findsOneWidget);
    expect(
      find.text(ptText.guideNext('4:00', ptText.guidePlunge)),
      findsOneWidget,
    );
    await wait(tester, 200);
    expect(find.text(ptText.guidePlunge), findsOneWidget);
    expect(
      find.text(ptText.timerFrenchPressRunning.toUpperCase()),
      findsOneWidget,
    );

    await tapText(tester, ptText.timerStop);
    expect(find.text(ptText.timerFrenchPressDone), findsOneWidget);
    await tapText(tester, ptText.timerSaveTasteLater);

    final shot = shotById(savedData(store), 'novo')!;
    expect(shot.method, BrewMethod.frenchPress);
    expect((shot.timeSeconds, shot.yieldGrams), (250, 450));
    expect(shot.basketSize, isNull);
  });

  testWidgets('em inglês', (tester) async {
    await open(tester, Routes.newShot('b1'), locales: const [english]);

    await tapText(tester, enText.shotStart);
    expect(find.text(enText.timerStart), findsOneWidget);
    await tester.tap(find.text(enText.timerStart));
    await wait(tester, 28);
    await tapText(tester, enText.timerStop);
    expect(find.text(enText.timerYieldTitle), findsOneWidget);
    expect(find.text(enText.timerYieldHint), findsOneWidget);
    expect(find.bySemanticsLabel(enText.stampOnTarget), findsOneWidget);
    // No tempo, mas com a proporção do lungo: longo (#185).
    for (var i = 0; i < 100; i++) {
      yieldDial(tester).onStep!(1);
    }
    await tester.pump();
    expect(find.bySemanticsLabel(enText.stampLong), findsOneWidget);
    expect(enText.stampShort, 'short');
    expect(enText.shotSaveUntimed, 'Save without timing');
  });

  test('o desenho só redesenha quando algo muda', () {
    const colors = ArtColors(
      ink: Colors.black,
      cup: Colors.white,
      coffee: Colors.brown,
      crema: Colors.orange,
      bean: Colors.brown,
    );
    TimerArtPainter painter({
      double progress = .5,
      BrewMethod method = BrewMethod.espresso,
    }) => TimerArtPainter(
      progress: progress,
      target: (start: .6, end: .9),
      fill: .5,
      method: method,
      colors: colors,
      gold: Colors.amber,
    );
    expect(painter().shouldRepaint(painter()), isFalse);
    expect(painter().shouldRepaint(painter(progress: .6)), isTrue);
    expect(
      painter().shouldRepaint(painter(method: BrewMethod.pourOver)),
      isTrue,
    );
    // Cada método com o seu desenho, com e sem café.
    for (final method in BrewMethod.values) {
      painter(method: method)
          .paint(Canvas(PictureRecorder()), const Size(300, 300));
    }
  });

  group('avisos sem o guia (#198)', () {
    /// Já houve um preparo de [method]: o guia não abre sozinho.
    BrewData brewedBefore(BrewMethod method) {
      final data = shotsData();
      return data.copyWith(
        shots: [
          ...data.shots,
          Shot(
            id: 'antes',
            beanId: 'b2',
            method: method,
            doseGrams: 30,
            yieldGrams: 450,
            timeSeconds: 260,
            createdAt: DateTime.utc(2026, 11, 26),
          ),
        ],
      );
    }

    /// O texto embaixo do cronômetro (#209): a etapa e a linha menor.
    void expectStep(String now, String? next) {
      expect(find.text(now), findsOneWidget);
      if (next != null) expect(find.text(next), findsOneWidget);
    }

    for (final size in [compactSize, expandedSize]) {
      testWidgets('prensa: a etapa atual embaixo do cronômetro (#209, $size)', (
        tester,
      ) async {
        await open(
          tester,
          Routes.newShot('b2', method: BrewMethod.frenchPress),
          data: brewedBefore(BrewMethod.frenchPress),
          size: size,
        );
        await setRecipe(tester, ptText.pourOverDoseLabel, '30');
        await setRecipe(tester, ptText.pourOverWaterLabel, '450');
        await tapText(tester, ptText.frenchPressStart);
        // Antes do "Começar", a receita.
        expect(find.text(ptText.timerFrenchPressHint('30', '450')), findsOne);
        await tester.tap(find.text(ptText.timerStart));
        await tester.pump();

        expectStep(ptText.guidePourAll('450'), '0:30 · ${ptText.guideStir}');
        expect(
          find.text(ptText.timerFrenchPressHint('30', '450')),
          findsNothing,
        );
        await wait(tester, 30);
        expectStep(ptText.guideStir, '0:45 · ${ptText.guideSteep('4:00')}');
        await wait(tester, 50);
        expectStep(ptText.guideSteep('4:00'), '4:00 · ${ptText.guidePlunge}');
        await wait(tester, 160);
        expectStep(ptText.guidePlunge, ptText.timerWindowUntil('5:00'));
        await wait(tester, 60);
        expectStep(ptText.alertWindowEnd, null);
        expect(find.text(ptText.guidePlunge), findsNothing);
        expect(find.textContaining(ptText.timerWindowUntil('')), findsNothing);

        // Parado, sai a etapa.
        await tapText(tester, ptText.timerStop);
        expect(find.text(ptText.alertWindowEnd), findsNothing);
      });
    }

    testWidgets('coado: a etapa atual embaixo do cronômetro (#209)', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.pourOver),
        data: brewedBefore(BrewMethod.pourOver),
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '15');
      await setRecipe(tester, ptText.pourOverWaterLabel, '250');
      await tapText(tester, ptText.pourOverStart);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();

      expectStep(
        ptText.guideBloom('30'),
        '0:30 · ${ptText.guidePourCircles('250')}',
      );
      await wait(tester, 65);
      expectStep(ptText.guidePourCircles('250'), '1:30 · ${ptText.guideDrain}');
      await wait(tester, 96);
      expectStep(ptText.guideDrain, ptText.timerWindowUntil('4:00'));
      await wait(tester, 84);
      expectStep(ptText.alertWindowEnd, null);
      await tapText(tester, ptText.timerStop);
    });

    test('a etapa atual em inglês (#209)', () {
      expect(enText.timerWindowUntil('4:00'), 'Ideal window until 4:00');
    });

    testWidgets('prensa: mexer, começo e fim (duas vezes) do período ideal', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.frenchPress),
        data: brewedBefore(BrewMethod.frenchPress),
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '30');
      await setRecipe(tester, ptText.pourOverWaterLabel, '450');
      await tapText(tester, ptText.frenchPressStart);
      expect(find.text(ptText.guidePourAll('450')), findsNothing);

      await tester.tap(find.text(ptText.timerStart));
      await wait(tester, 20);
      expect((chime.prepared, chime.played), (1, 0));
      await wait(tester, 10);
      expect(chime.played, 1, reason: '0:30, mexer');
      // O "tampe e espere" de 0:45 é só do guia.
      await wait(tester, 20);
      expect(chime.played, 1);
      await wait(tester, 190);
      expect(chime.played, 2, reason: '4:00, começo do período ideal');
      await wait(tester, 60);
      expect(chime.played, 3, reason: '5:00, fim do período ideal');
      await tester.pump(const Duration(milliseconds: 1200));
      expect(chime.played, 4, reason: 'o fim toca duas vezes');
      await wait(tester, 120);
      expect(chime.played, 4);
      await tapText(tester, ptText.timerStop);
    });

    testWidgets('coado: círculos, drenar, começo e fim do período ideal', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.pourOver),
        data: brewedBefore(BrewMethod.pourOver),
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '15');
      await setRecipe(tester, ptText.pourOverWaterLabel, '250');
      await tapText(tester, ptText.pourOverStart);

      await tester.tap(find.text(ptText.timerStart));
      for (final (seconds, played) in [(30, 1), (60, 2), (60, 3), (90, 4)]) {
        await wait(tester, seconds);
        expect(chime.played, played);
      }
      // Parar antes da segunda colher do fim: ela não toca.
      await tapText(tester, ptText.timerStop);
      await tester.pump(const Duration(seconds: 2));
      expect(chime.played, 4);
    });
  });

  group('notificações no app do iPhone (#204)', () {
    testWidgets('o "Começar" agenda os avisos, com o texto de cada um', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.frenchPress),
        native: true,
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '30');
      await tapOn(tester, find.text(ptText.pourOverUseSuggestion('450')));
      await tapText(tester, ptText.guideStartWith);
      expect(notifications.scheduled, isEmpty);

      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();

      final (start, alerts) = notifications.scheduled.single;
      expect(start, today);
      final method = ptText.methodFrenchPress;
      expect(
        [for (final a in alerts) (a.after.inSeconds, a.title, a.body, a.twice)],
        [
          (30, '$method · 0:30', ptText.guideStir, false),
          (45, '$method · 0:45', ptText.guideSteep('4:00'), false),
          (240, '$method · 4:00', ptText.guidePlunge, false),
          (300, '$method · 5:00', ptText.alertWindowEnd, true),
        ],
      );

      // Voltando do fundo depois do 4:00, a colher não repete o aviso: a
      // notificação já tocou. Um aviso na hora toca normalmente.
      await wait(tester, 30);
      expect(chime.played, 1);
      await wait(tester, 230);
      expect(chime.played, 1);
      await wait(tester, 40);
      expect(chime.played, 2);

      await tapText(tester, ptText.timerStop);
      expect(notifications.cancelled, greaterThanOrEqualTo(1));
    });

    testWidgets('coado: o começo do período ideal tem texto próprio', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.pourOver),
        native: true,
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '15');
      await setRecipe(tester, ptText.pourOverWaterLabel, '250');
      await tapText(tester, ptText.guideStartWith);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();

      final (_, alerts) = notifications.scheduled.single;
      expect(
        [for (final a in alerts) a.body],
        [
          ptText.guidePourCircles('250'),
          ptText.guideDrain,
          ptText.alertWindowStart,
          ptText.alertWindowEnd,
        ],
      );
      await tapText(tester, ptText.timerStop);
    });

    testWidgets('espresso sem o guia: nada a agendar', (tester) async {
      await open(tester, Routes.newShot('b1'), native: true);
      await tapText(tester, ptText.shotStart);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();
      expect(notifications.scheduled, isEmpty);
      await tapText(tester, ptText.timerStop);
    });

    test('em inglês', () {
      expect(enText.alertWindowStart, 'The ideal window has started');
      expect(enText.alertWindowEnd, 'Past the ideal window');
    });
  });

  group('Live Activity (#205)', () {
    testWidgets('prensa: abre no "Começar", segue as etapas e fecha', (
      tester,
    ) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.frenchPress),
        native: true,
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '30');
      await tapOn(tester, find.text(ptText.pourOverUseSuggestion('450')));
      await tapText(tester, ptText.guideStartWith);
      expect(live.calls, isEmpty);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();

      final brew = live.calls.single as LiveBrew;
      expect(brew.method, ptText.methodFrenchPress);
      expect(brew.window, ptText.liveActivityWindow('4:00–5:00'));
      expect(brew.startedAt, today);
      expect(brew.target, (min: 240, max: 300));
      expect(brew.steps, [
        (at: 0, title: ptText.guidePourAll('450')),
        (at: 30, title: ptText.guideStir),
        (at: 45, title: ptText.guideSteep('4:00')),
        (at: 240, title: ptText.guidePlunge),
      ]);
      expect(brew.stepOf, [
        for (var i = 1; i <= 4; i++) ptText.liveActivityStepOf(i, 4),
      ]);
      expect(brew.stepOf.last, 'etapa 4 de 4');
      expect(brew.stepAt, ['aos 0:00', 'aos 0:30', 'aos 0:45', 'aos 4:00']);

      // Uma atualização por troca de etapa, mesmo pulando uma (o app
      // voltando do fundo).
      await wait(tester, 10);
      await wait(tester, 25);
      await wait(tester, 230);
      await tapText(tester, ptText.timerStop);
      expect(live.calls.skip(1), [1, 3, 'end']);
    });

    testWidgets('recomeçar fecha e o "Começar" abre de novo', (tester) async {
      await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.pourOver),
        native: true,
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '15');
      await setRecipe(tester, ptText.pourOverWaterLabel, '250');
      await tapText(tester, ptText.guideStartWith);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();
      await tapText(tester, ptText.timerRestart);
      expect(live.calls.skip(1), ['end']);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();
      expect(live.calls.last, isA<LiveBrew>());
      // Fechar o cronômetro também fecha a atividade.
      await tester.tap(find.byTooltip(ptText.actionClose));
      await tester.pumpAndSettle();
      expect(live.calls.last, 'end');
    });

    testWidgets('espresso: sem Live Activity', (tester) async {
      await open(tester, Routes.newShot('b1'), native: true);
      await tapText(tester, ptText.shotStart);
      await tester.tap(find.text(ptText.timerStart));
      await wait(tester, 30);
      await tapText(tester, ptText.timerStop);
      expect(live.calls, isEmpty);
    });

    test('em inglês', () {
      expect(enText.liveActivityWindow('4:00–5:00'), 'ideal window 4:00–5:00');
      expect(enText.liveActivityStepOf(3, 4), 'step 3 of 4');
      expect(enText.liveActivityAt('4:00'), 'at 4:00');
    });
  });

  group('botões da Live Activity (#223)', () {
    Future<MemoryLocalStore> pressRunning(WidgetTester tester) async {
      final store = await open(
        tester,
        Routes.newShot('b2', method: BrewMethod.frenchPress),
        native: true,
      );
      await setRecipe(tester, ptText.pourOverDoseLabel, '30');
      await tapOn(tester, find.text(ptText.pourOverUseSuggestion('450')));
      await tapText(tester, ptText.guideStartWith);
      await tester.tap(find.text(ptText.timerStart));
      await tester.pump();
      return store;
    }

    testWidgets('os textos dos botões vão para a atividade', (tester) async {
      await pressRunning(tester);
      final brew = live.calls.single as LiveBrew;
      expect(brew.restart, ptText.timerRestart);
      expect(brew.stop, ptText.timerStop);
    });

    testWidgets('parar: salva direto, com a hora do toque (#232)', (
      tester,
    ) async {
      final store = await pressRunning(tester);
      await wait(tester, 90);
      now = now.add(const Duration(seconds: 5));
      final at = today.add(const Duration(seconds: 92));
      final handled = live.onAction!('stop', at);
      await tester.pumpAndSettle();
      expect(await handled, isTrue);

      expect(live.calls.last, 'end');
      // Os avisos param no toque e, de novo, ao fechar o cronômetro.
      expect(notifications.cancelled, 2);
      // Sem a folha: a extração já está salva, sem avaliação.
      expect(find.text(ptText.timerFrenchPressDone), findsNothing);
      final shot = shotById(savedData(store), 'novo')!;
      expect(shot.method, BrewMethod.frenchPress);
      expect(shot.timeSeconds, 92);
      expect(shot.rating, isNull);
      expect(find.byType(BeanDetailPane), findsOneWidget);
      // E o lembrete de avaliar, 5 minutos depois.
      final (id, remindAt, title, route) = notifications.reminders.single;
      expect(id, 'novo');
      expect(remindAt, now.add(const Duration(minutes: 5)));
      expect(title, 'Como ficou a prensa francesa?');
      expect(route, Routes.tasteShot('b2', 'novo'));
    });

    test('o lembrete de avaliar em inglês', () {
      expect(
        enText.tasteReminderTitle('frenchPress'),
        'How did the French press turn out?',
      );
      expect(
        enText.tasteReminderTitle('pourOver'),
        'How did the pour-over turn out?',
      );
      expect(
        enText.tasteReminderTitle('espresso'),
        'How did the espresso turn out?',
      );
      expect(enText.tasteReminderBody, 'Tap to rate it.');
      expect(ptText.tasteReminderTitle('pourOver'), 'Como ficou o coado?');
    });

    testWidgets('recomeçar: volta a contar, na mesma atividade', (
      tester,
    ) async {
      await pressRunning(tester);
      await wait(tester, 40);
      final at = now;
      expect(await live.onAction!('restart', at), isTrue);
      await tester.pump();

      expect(live.calls.skip(1), [1, ('restart', at)]);
      expect(notifications.cancelled, 1);
      expect(notifications.scheduled.last.$1, at);
      expect(timeShown('0:00'), findsWidgets);
      expect(find.text(ptText.timerStop), findsOneWidget);

      // A atividade segue as etapas do novo começo.
      await wait(tester, 31);
      expect(live.calls.last, 1);
    });

    testWidgets('fora do preparo, ou de antes dele, não atende', (
      tester,
    ) async {
      await pressRunning(tester);
      final before = today.subtract(const Duration(seconds: 1));
      expect(await live.onAction!('stop', before), isFalse);
      expect(await live.onAction!('pause', now), isFalse);
      await tapText(tester, ptText.timerRestart);
      expect(await live.onAction!('stop', now), isFalse);
      expect(live.calls.skip(1), ['end']);

      // Fechar o cronômetro solta os botões.
      expect(live.listened, 1);
      await tester.tap(find.byTooltip(ptText.actionClose));
      await tester.pumpAndSettle();
      expect(live.listened, 2);
      expect(live.onAction, isNull);
    });
  });
}
