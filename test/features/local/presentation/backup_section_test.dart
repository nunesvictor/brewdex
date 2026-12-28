import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/local/presentation/backup_section.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_backup_files.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> openSettings(
  WidgetTester tester,
  FakeBackupFiles files, {
  LocalStore? store,
  List<Locale> locales = const [portuguese],
  Size size = compactSize,
}) async {
  // A seção fica embaixo: tela alta para caber tudo sem rolar.
  await pumpFullApp(
    tester,
    store: store ?? storeWith(grinderData(shots: 2)),
    location: Routes.settings,
    locales: locales,
    size: Size(size.width, 1200),
    overrides: [
      backupFilesProvider.overrideWithValue(files),
      clockProvider.overrideWithValue(() => today),
    ],
  );
}

Future<void> tapImport(WidgetTester tester) async {
  await tester.tap(find.text(ptText.backupImport));
  await tester.pumpAndSettle();
}

/// O backup de [data] como arquivo escolhido.
FakeBackupFiles picking(BrewData data) => FakeBackupFiles(
  picked: textFile('antigo.json', encodeBackup(BrewFile.of(data))),
);

void main() {
  testWidgets('exportar baixa o documento com a data no nome', (tester) async {
    final files = FakeBackupFiles();
    await openSettings(tester, files);

    expect(find.text(ptText.backupHint), findsOneWidget);
    await tester.tap(find.text(ptText.backupExport));
    await tester.pumpAndSettle();

    expect(files.saved.keys, ['brewdex-2026-11-28.json']);
    // A folha do iPad sai do cartão do backup (#193).
    expect(files.origin, isNotNull);
    expect(files.origin!.isEmpty, isFalse);
    expect(
      decodeBackup(files.saved.values.single.codeUnits).data,
      grinderData(shots: 2),
    );
    expect(
      find.text(ptText.backupExported('brewdex-2026-11-28.json')),
      findsOneWidget,
    );
  });

  testWidgets('exportar que falha avisa', (tester) async {
    await openSettings(tester, FakeBackupFiles(failSave: true));

    await tester.tap(find.text(ptText.backupExport));
    await tester.pumpAndSettle();

    expect(find.text(ptText.backupExportError), findsOneWidget);
  });

  testWidgets('importar: compara, e substituir troca tudo', (tester) async {
    final store = storeWith(grinderData(shots: 2));
    await openSettings(tester, picking(shotsData()), store: store);

    await tapImport(tester);

    // A folha (#148): o arquivo, o que ele traz e o que há hoje.
    expect(find.byType(ConfirmImport), findsOneWidget);
    expect(find.text('antigo.json'), findsOneWidget);
    expect(find.text(ptText.backupConfirmBody('antigo.json')), findsOneWidget);
    // Hoje: 0 grãos, 2 moedores, 2 extrações, 0 leites; arquivo: 2, 2, 3, 0.
    Finder row(String label, String text) => find.descendant(
      of: find.widgetWithText(RecipeRow, label),
      matching: find.text(text),
    );
    expect(row(ptText.beansTitle, '2'), findsOneWidget);
    expect(row(ptText.beansTitle, ptText.backupToday(0)), findsOneWidget);
    expect(row(ptText.shotsTitle, '3'), findsOneWidget);
    expect(row(ptText.shotsTitle, ptText.backupToday(2)), findsOneWidget);
    expect(row(ptText.milksTitle, '0'), findsOneWidget);
    await tester.tap(find.text(ptText.backupReplace));
    await tester.pumpAndSettle();

    expect(find.text(ptText.backupImported), findsOneWidget);
    expect(savedData(store), shotsData());
  });

  testWidgets('importar e cancelar não muda nada', (tester) async {
    final store = storeWith(grinderData(shots: 2));
    await openSettings(tester, picking(shotsData()), store: store);

    await tapImport(tester);
    await tester.tap(find.text(ptText.actionCancel));
    await tester.pumpAndSettle();

    expect(store.writes, 0);
  });

  testWidgets('desistir de escolher o arquivo não abre nada', (tester) async {
    await openSettings(tester, FakeBackupFiles());

    await tapImport(tester);

    expect(find.byType(ConfirmImport), findsNothing);
  });

  for (final (name, files, message) in [
    (
      'não é um backup',
      FakeBackupFiles(picked: textFile('foto.json', 'nada')),
      ptText.backupUnreadable,
    ),
    (
      'de versão mais nova',
      FakeBackupFiles(picked: textFile('novo.json', '{"schemaVersion":99}')),
      ptText.backupNewerVersion,
    ),
    (
      'que não deu para ler',
      FakeBackupFiles(failPick: true),
      ptText.backupUnreadable,
    ),
  ]) {
    testWidgets('arquivo $name: recusado, nada muda', (tester) async {
      final store = storeWith(grinderData(shots: 2));
      await openSettings(tester, files, store: store);

      await tapImport(tester);

      expect(find.text(ptText.backupRefusedTitle), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      await tester.tap(find.text(ptText.actionOk));
      await tester.pumpAndSettle();
      expect(store.writes, 0);
    });
  }

  testWidgets('com os dados salvos ilegíveis: sem exportar, mas importa', (
    tester,
  ) async {
    final store = MemoryLocalStore('{quebrado');
    await openSettings(tester, picking(shotsData()), store: store);

    final export = tester.widget<ListTile>(
      find.widgetWithText(ListTile, ptText.backupExport),
    );
    expect(export.enabled, isFalse);
    await tapImport(tester);
    // Hoje: nada a comparar, só o que vem no arquivo.
    expect(find.textContaining(ptText.backupToday(0)), findsNothing);
    expect(find.textContaining(ptText.backupToday(2)), findsNothing);
    await tester.tap(find.text(ptText.backupReplace));
    await tester.pumpAndSettle();

    expect(savedData(store), shotsData());
    expect(find.text(ptText.grinderCount(2)), findsOneWidget);
  });

  testWidgets('substituir que falha avisa e não muda', (tester) async {
    final raw = storeWith(grinderData(shots: 2)).raw;
    await openSettings(
      tester,
      picking(shotsData()),
      store: FailingLocalStore(raw),
    );

    await tapImport(tester);
    await tester.tap(find.text(ptText.backupReplace));
    await tester.pumpAndSettle();

    expect(find.text(ptText.saveError), findsOneWidget);
  });

  testWidgets('em tela larga e em inglês', (tester) async {
    await openSettings(
      tester,
      FakeBackupFiles(),
      locales: const [english],
      size: expandedSize,
    );

    expect(find.text(enText.settingsData.toUpperCase()), findsOneWidget);
    expect(find.text(enText.backupExport), findsOneWidget);
    expect(find.text(enText.backupImport), findsOneWidget);
  });
}
