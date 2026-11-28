import 'dart:async';

import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/helpers.dart';

/// Um armazenamento que só responde quando o teste manda.
class SlowStore implements LocalStore {
  final reading = Completer<String?>();

  @override
  Future<String?> read() => reading.future;

  @override
  Future<void> write(String raw) async {}
}

/// Um armazenamento cuja leitura falha de um jeito inesperado.
class BrokenStore implements LocalStore {
  @override
  Future<String?> read() => Future.error(StateError('sem acesso'));

  @override
  Future<void> write(String raw) async {}
}

Widget view() => BrewDataView(
  builder: (context, data) => Text('${data.grinders.length} moedores'),
);

void main() {
  testWidgets('carregando: um indicador; depois, os dados', (tester) async {
    final store = SlowStore();
    await pumpWidgetApp(tester, view(), store: store);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    store.reading.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('0 moedores'), findsOneWidget);
  });

  for (final (name, store, text) in [
    ('ilegível', MemoryLocalStore('{x'), ptText.dataUnreadable),
    (
      'de uma versão mais nova',
      MemoryLocalStore('{"schemaVersion":99}'),
      ptText.dataNewerVersion,
    ),
    ('falha inesperada', BrokenStore(), ptText.dataUnknownError),
  ]) {
    testWidgets('dados $name: explica e diz que nada foi apagado', (
      tester,
    ) async {
      await pumpWidgetApp(tester, view(), store: store);
      await tester.pumpAndSettle();

      expect(find.text(ptText.dataLoadError), findsOneWidget);
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('em inglês', (tester) async {
    await pumpWidgetApp(
      tester,
      view(),
      store: MemoryLocalStore('{x'),
      locale: english,
    );
    await tester.pumpAndSettle();

    expect(find.text(enText.dataLoadError), findsOneWidget);
  });
}
