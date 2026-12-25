import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';

/// O histórico do navegador, no teste: quantas vezes o app voltou.
class FakePageHistory extends PageHistory {
  FakePageHistory() : super(available: true);

  int backs = 0;

  @override
  void back() => backs++;
}

/// O que o app avisou ao "navegador": o endereço e se substituiu a entrada
/// atual (em vez de criar outra).
class HistoryLog {
  HistoryLog(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method == 'routeInformationUpdated') {
          final args = call.arguments as Map;
          entries.add((
            uri: args['uri'] as String,
            replace: args['replace'] as bool,
          ));
        }
        return null;
      },
    );
  }

  final entries = <({String uri, bool replace})>[];
}

Future<void> openApp(WidgetTester tester, {PageHistory? history}) =>
    pumpFullApp(
      tester,
      store: storeWith(shotsData()),
      overrides: [
        clockProvider.overrideWithValue(() => today),
        newIdProvider.overrideWithValue(() => 'novo'),
        if (history != null) pageHistoryProvider.overrideWithValue(history),
      ],
    );

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openBean(WidgetTester tester) =>
    tap(tester, find.text('Mantiqueira'));

Future<void> editBean(WidgetTester tester) async {
  await tap(tester, find.byTooltip(ptText.beanActions('Mantiqueira')));
  await tap(tester, find.text(ptText.actionEdit));
}

Future<void> save(WidgetTester tester) =>
    tap(tester, find.text(ptText.actionSave));

void main() {
  test('fora do navegador, não há histórico', () {
    final container = createContainer();

    expect(container.read(pageHistoryProvider).available, isFalse);
    expect(
      () => const PageHistory(available: true).back(),
      throwsUnsupportedError,
    );
  });

  group('com o histórico do navegador', () {
    testWidgets('editar o grão e salvar volta, sem entrada nova', (
      tester,
    ) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await openBean(tester);
      await editBean(tester);
      final log = HistoryLog(tester);

      await save(tester);

      expect(history.backs, 1);
      expect(log.entries, isEmpty);
    });

    testWidgets('fechar a nova extração volta', (tester) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await openBean(tester);
      await tap(tester, find.text(ptText.shotNew));
      // "Nova extração" pergunta o método (#63).
      await tap(tester, find.text(ptText.methodEspresso));

      await tap(tester, find.byTooltip(ptText.actionClose));

      expect(history.backs, 1);
    });

    testWidgets('editar uma extração e salvar volta', (tester) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await openBean(tester);
      await tap(tester, find.byTooltip(ptText.shotActions).first);
      await tap(tester, find.text(ptText.shotEditBrew));

      await save(tester);

      expect(history.backs, 1);
    });

    testWidgets('Repetir e fechar volta', (tester) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await openBean(tester);
      await tap(tester, find.text(ptText.referenceRepeat));

      await tap(tester, find.byTooltip(ptText.actionClose));

      expect(history.backs, 1);
    });

    testWidgets('grão novo: fechar volta; salvar troca pelo grão', (
      tester,
    ) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await tap(tester, find.byType(BarAction));
      await tap(tester, find.byTooltip(ptText.actionClose));
      expect(history.backs, 1);
      // O navegador voltaria à lista; aqui, o teste volta.
      appRouter(tester).go(Routes.home);
      await tester.pumpAndSettle();

      await tap(tester, find.byType(BarAction));
      await tester.enterText(
        find.widgetWithText(TextField, ptText.beanRoasterLabel),
        'Orfeu',
      );
      await tester.enterText(
        find.widgetWithText(TextField, ptText.beanNameLabel),
        'Japy',
      );
      final log = HistoryLog(tester);
      await save(tester);

      expect(history.backs, 1);
      expect(log.entries, [(uri: Routes.bean('novo'), replace: true)]);
    });

    testWidgets('arquivar volta à lista', (tester) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      await openBean(tester);
      await tap(tester, find.byTooltip(ptText.beanActions('Mantiqueira')));

      await tap(tester, find.text(ptText.actionArchive));

      expect(history.backs, 1);
    });

    testWidgets('formulário aberto por um link: troca a entrada', (
      tester,
    ) async {
      final history = FakePageHistory();
      await openApp(tester, history: history);
      appRouter(tester).go(Routes.editBean('b1'));
      await tester.pumpAndSettle();
      final log = HistoryLog(tester);

      await save(tester);

      expect(history.backs, 0);
      expect(log.entries, [(uri: Routes.bean('b1'), replace: true)]);
    });
  });

  testWidgets('sem o histórico do navegador, troca a entrada', (tester) async {
    await openApp(tester);
    await openBean(tester);
    await editBean(tester);
    final log = HistoryLog(tester);

    await save(tester);

    expect(log.entries, [(uri: Routes.bean('b1'), replace: true)]);
    expect(find.byType(BeansPage), findsNothing);
  });
}
