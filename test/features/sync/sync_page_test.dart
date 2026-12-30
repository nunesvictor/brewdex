import 'dart:convert';

import 'package:brewdex/app.dart';
import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/config/app_url.dart';
import 'package:brewdex/core/config/dropbox.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/sync/data/sync_session.dart';
import 'package:brewdex/features/sync/domain/sync_engine.dart';
import 'package:brewdex/features/sync/presentation/sync_page.dart';
import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_backup_files.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';
import 'fake_dropbox.dart';

const home = 'https://x.github.io/brewdex/';

/// A página do navegador, sem navegador: o endereço é o do teste, e sair
/// ou trocar o endereço só fica anotado.
class FakeBrowser extends Browser {
  FakeBrowser([String page = home, bool inPage = true])
    : page = Uri.parse(page),
      super(inPage: inPage);

  @override
  final Uri page;
  final opened = <Uri>[];
  final replaced = <Uri>[];

  @override
  Future<void> open(Uri url) async => opened.add(url);

  @override
  void replace(Uri url) => replaced.add(url);

  /// O que a janela de login do iOS devolve para a URL aberta (#214); sem
  /// ele, a pessoa cancelou.
  Uri Function(Uri url)? back;
  final authenticated = <(Uri, String)>[];

  @override
  Future<Uri> Function(Uri url, String callbackScheme) get authenticate =>
      (url, scheme) async {
        authenticated.add((url, scheme));
        final back = this.back;
        if (back == null) throw Exception('CANCELED');
        return back(url);
      };
}

/// O que o teste usa para montar o app com o sync.
class SyncSetup {
  SyncSetup({String page = home, BrewData? data, bool inPage = true})
    : browser = FakeBrowser(page, inPage),
      store = storeWith(data ?? shotsData());

  final dropbox = FakeDropbox();

  /// O endereço do app publicado, no build do app do iPhone (#214).
  Uri? appUrl = Uri.parse('https://x.github.io/brewdex/');
  final FakeBrowser browser;
  final sessions = MemoryLocalStore();
  final MemoryLocalStore store;

  SyncSessionStore get sessionStore => SyncSessionStore(sessions);

  /// Já conectado, como depois de um login.
  Future<void> connected() => sessionStore.write(
    const SyncSession(refreshToken: 'rt', account: 'Ana B.'),
  );

  List<Override> get overrides => [
    dropboxAppKeyProvider.overrideWithValue('chave'),
    appUrlProvider.overrideWithValue(appUrl),
    syncDioProvider.overrideWithValue(dropbox.dio()),
    browserProvider.overrideWithValue(browser),
    syncSessionStoreProvider.overrideWithValue(sessionStore),
    deviceStorageProvider.overrideWithValue(MemoryLocalStore('aparelho')),
    clockProvider.overrideWithValue(() => today),
  ];

  Future<void> pump(
    WidgetTester tester, {
    String? location,
    Size size = compactSize,
    List<Locale> locales = const [portuguese],
  }) => pumpFullApp(
    tester,
    store: store,
    location: location,
    size: size,
    locales: locales,
    overrides: overrides,
  );

  BrewData get saved => savedData(store);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem a App key, Ajustes não mostra o sync', (tester) async {
    await pumpFullApp(tester, location: Routes.settings);

    expect(find.text(ptText.syncTitle), findsNothing);
  });

  testWidgets('desligado: Ajustes mostra a linha, que abre a tela', (
    tester,
  ) async {
    await SyncSetup().pump(tester, location: Routes.settings);

    expect(find.text(ptText.syncOff), findsOneWidget);
    expect(find.text(ptText.backupHint), findsOneWidget);
    await tapText(tester, ptText.syncTitle);

    expect(find.byType(SyncPage), findsOneWidget);
    expect(find.text(ptText.syncLocalOnly), findsOneWidget);
    expect(find.text(ptText.syncBenefitDevices), findsOneWidget);
    expect(find.text(ptText.syncTurnOffAnytime), findsOneWidget);
  });

  testWidgets('Conectar sai para o login do Dropbox, com PKCE', (tester) async {
    final setup = SyncSetup();
    await setup.pump(tester, location: Routes.sync);

    await tapText(tester, ptText.syncConnect);

    final url = setup.browser.opened.single;
    expect(url.host, 'www.dropbox.com');
    expect(url.queryParameters['client_id'], 'chave');
    expect(url.queryParameters['redirect_uri'], home);
    final session = await setup.sessionStore.read();
    expect(url.queryParameters['state'], session.state);
    expect(session.verifier, isNotNull);
  });

  testWidgets('volta do login: conecta e envia os dados ao Dropbox', (
    tester,
  ) async {
    final setup = SyncSetup(page: '$home?code=bom&state=s');
    await setup.sessionStore.write(
      const SyncSession(verifier: 'v', state: 's'),
    );
    await setup.pump(tester);

    expect(setup.browser.replaced, [Uri.parse(home)]);
    expect(find.byType(SyncPage), findsOneWidget);
    expect(find.text(ptText.syncDropboxOf('Ana B.')), findsOneWidget);
    expect(find.text(ptText.syncDone(ptText.syncJustNow)), findsOneWidget);
    expect(find.text(ptText.syncFile), findsOneWidget);
    expect(
      decodeBrewData(setup.dropbox.content).shots.length,
      shotsData().shots.length,
    );
    expect((await setup.sessionStore.read()).refreshToken, 'rt-v');
  });

  group('primeira conexão com dados nos dois lados', () {
    Future<SyncSetup> back(WidgetTester tester) async {
      final setup = SyncSetup(page: '$home?code=bom&state=s');
      setup.dropbox.put(encodeBrewFile(BrewFile.of(beansData())));
      await setup.sessionStore.write(
        const SyncSession(verifier: 'v', state: 's'),
      );
      await setup.pump(tester);
      return setup;
    }

    testWidgets('mostra o que há em cada lado; usar só os do Dropbox', (
      tester,
    ) async {
      final setup = await back(tester);

      expect(find.text(ptText.syncFirstTitle), findsOneWidget);
      expect(
        find.text(
          '${ptText.syncInDropbox}: 4 grãos · 1 moedor · 3 extrações',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          '${ptText.syncOnThisDevice}: 2 grãos · 2 moedores · 3 extrações',
          findRichText: true,
        ),
        findsOneWidget,
      );
      await tapText(tester, ptText.syncFirstUseRemote);
      await tapText(tester, ptText.actionContinue);

      expect(setup.saved.beans.length, 4);
      expect(setup.saved.grinders, beansData().grinders);
      expect(find.text(ptText.syncFirstTitle), findsNothing);
    });

    testWidgets('juntar os dois (o padrão)', (tester) async {
      final setup = await back(tester);

      await tapText(tester, ptText.actionContinue);

      expect(setup.saved.grinders.length, 2);
      expect(decodeBrewData(setup.dropbox.content).grinders.length, 2);
    });

    testWidgets('cancelar desconecta', (tester) async {
      final setup = await back(tester);

      await tapText(tester, ptText.actionCancel);

      expect(find.text(ptText.syncConnect), findsOneWidget);
      expect((await setup.sessionStore.read()).connected, isFalse);
    });
  });

  testWidgets('login recusado: o motivo na tela de Sincronização', (
    tester,
  ) async {
    final setup = SyncSetup(
      page: '$home?error=access_denied&error_description=Negado',
    );
    await setup.pump(tester);

    expect(setup.browser.replaced, [Uri.parse(home)]);
    expect(find.text(ptText.syncErrorLoginRefusedBecause('Negado')), findsOne);
    expect(find.text(ptText.syncConnect), findsOneWidget);
  });

  testWidgets('código que o Dropbox recusa: o motivo dele', (tester) async {
    final setup = SyncSetup(page: '$home?code=velho&state=s');
    await setup.sessionStore.write(
      const SyncSession(verifier: 'v', state: 's'),
    );
    await setup.pump(tester);

    expect(
      find.text(
        ptText.syncErrorLoginRefusedBecause(
          'refresh token is invalid or revoked',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('acesso negado logo depois do login', (tester) async {
    final setup = SyncSetup(page: '$home?code=bom&state=s');
    setup.dropbox.revoked = true;
    await setup.sessionStore.write(
      const SyncSession(verifier: 'v', state: 's'),
    );
    await setup.pump(tester);

    expect(find.text(ptText.syncErrorAccessExpired), findsOneWidget);
  });

  for (final (name, local) in [
    ('só grãos', BrewData(beans: beansData().beans)),
    ('só extrações', BrewData(shots: shotsData().shots)),
  ]) {
    testWidgets('primeira conexão, aqui $name: pergunta', (tester) async {
      final setup = SyncSetup(page: '$home?code=bom&state=s', data: local);
      setup.dropbox.put(encodeBrewFile(BrewFile.of(shotsData())));
      await setup.sessionStore.write(
        const SyncSession(verifier: 'v', state: 's'),
      );
      await setup.pump(tester);

      expect(find.text(ptText.syncFirstTitle), findsOneWidget);
    });
  }

  testWidgets('primeira conexão, aparelho vazio: só recebe', (tester) async {
    final setup = SyncSetup(
      page: '$home?code=bom&state=s',
      data: const BrewData(),
    );
    setup.dropbox.put(encodeBrewFile(BrewFile.of(shotsData())));
    await setup.sessionStore.write(
      const SyncSession(verifier: 'v', state: 's'),
    );
    await setup.pump(tester);

    expect(find.text(ptText.syncFirstTitle), findsNothing);
    expect(setup.saved.shots.length, shotsData().shots.length);
  });

  testWidgets('conectado sem o nome da conta: só "Dropbox"', (tester) async {
    final setup = SyncSetup();
    await setup.sessionStore.write(const SyncSession(refreshToken: 'rt'));
    await setup.pump(tester, location: Routes.sync);

    expect(find.text(ptText.syncDropbox), findsOneWidget);
  });

  testWidgets('sem internet na volta do login', (tester) async {
    final setup = SyncSetup(page: '$home?code=bom&state=s');
    setup.dropbox.offline = true;
    await setup.sessionStore.write(
      const SyncSession(verifier: 'v', state: 's'),
    );
    await setup.pump(tester);

    expect(find.text(ptText.syncErrorOffline), findsOneWidget);
  });

  group('conectado', () {
    testWidgets('ao abrir o app, sincroniza; Sincronizar agora também', (
      tester,
    ) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(tester, location: Routes.settings);

      // O sync ao abrir o app (#45) já enviou.
      expect(find.text(ptText.syncDone(ptText.syncJustNow)), findsOneWidget);
      // Ligado, o lembrete de Dados fala do Dropbox (#52).
      expect(find.text(ptText.backupHintSynced), findsOneWidget);
      expect(find.text(ptText.backupHint), findsNothing);
      expect(setup.dropbox.content, isNotNull);
      await tapText(tester, ptText.syncTitle);
      expect(find.text(ptText.syncDropboxOf('Ana B.')), findsOneWidget);
      setup.dropbox.put({'schemaVersion': 99});
      await tapText(tester, ptText.syncNow);
      expect(find.text(ptText.syncErrorNewerData), findsOneWidget);
      setup.dropbox.file = null;
      await tapText(tester, ptText.syncNow);

      expect(find.text(ptText.syncDone(ptText.syncJustNow)), findsOneWidget);
      expect(setup.dropbox.content, isNotNull);
      expect(
        (await setup.sessionStore.read()).lastSync!.isAtSameMomentAs(today),
        isTrue,
      );
    });

    testWidgets('sem internet: avisa, e os dados ficam', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.dropbox.offline = true;
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncNow);

      expect(find.text(ptText.syncOffline), findsOneWidget);
      expect(find.text(ptText.syncErrorOffline), findsOneWidget);
    });

    testWidgets('acesso revogado: pede para conectar de novo', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.dropbox.revoked = true;
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncNow);

      expect(find.text(ptText.syncFailed), findsWidgets);
      expect(find.text(ptText.syncErrorAccessExpired), findsOneWidget);
    });

    testWidgets('arquivo de uma versão mais nova: recusa', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.dropbox.put({'schemaVersion': 99});
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncNow);

      expect(find.text(ptText.syncErrorNewerData), findsOneWidget);
      expect(setup.saved, shotsData());
    });

    testWidgets('arquivo que não é do BrewDex', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.dropbox.file = utf8.encode('{quebrado');
      setup.dropbox.put({'schemaVersion': 1, 'beans': 'x'});
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncNow);

      expect(find.text(ptText.syncErrorUnreadableData), findsOneWidget);
    });

    testWidgets('resposta inesperada do Dropbox', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.dropbox
        ..forced = (status: 500, body: {'error_summary': 'pane'})
        ..forcedOn = 'get_metadata';
      // O sync ao abrir o app já encontra a resposta.
      await setup.pump(tester, location: Routes.sync);

      expect(find.textContaining('pane'), findsOneWidget);
    });

    testWidgets('Desconectar pergunta e desliga', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncDisconnect);
      expect(find.text(ptText.syncDisconnectMessage), findsOneWidget);
      await tapText(tester, ptText.actionCancel);
      expect(find.text(ptText.syncNow), findsOneWidget);

      await tapText(tester, ptText.syncDisconnect);
      await tapText(tester, ptText.syncDisconnect);

      expect(find.text(ptText.syncConnect), findsOneWidget);
      expect((await setup.sessionStore.read()).connected, isFalse);
      expect(setup.saved, shotsData());
    });

    testWidgets('em tela larga e em inglês', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(
        tester,
        location: Routes.sync,
        size: expandedSize,
        locales: const [english],
      );

      expect(find.text(enText.syncTitle), findsOneWidget);
      expect(find.text(enText.syncDropboxOf('Ana B.')), findsOneWidget);
      expect(find.text(enText.syncWhen), findsOneWidget);
      expect(find.text(enText.syncDisconnectNote), findsOneWidget);
    });
  });

  testWidgets('o lembrete de Dados em inglês, ligado', (tester) async {
    final setup = SyncSetup();
    await setup.connected();
    await setup.pump(
      tester,
      location: Routes.settings,
      locales: const [english],
    );

    expect(find.text(enText.backupHintSynced), findsOneWidget);
  });

  testWidgets('desligado, em inglês', (tester) async {
    await SyncSetup().pump(
      tester,
      location: Routes.sync,
      locales: const [english],
    );

    expect(find.text(enText.syncLocalOnly), findsOneWidget);
    expect(find.text(enText.syncConnect), findsOneWidget);
  });

  group('automático (#45)', () {
    BrewDataNotifier notifierOf(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(BrewDexApp)))
            .read(brewDataProvider.notifier);

    Future<void> addGrinder(WidgetTester tester, String id) =>
        notifierOf(tester).change(
          (data) => data.copyWith(
            grinders: [
              ...data.grinders,
              Grinder(id: id, name: id, createdAt: DateTime.utc(2026)),
            ],
          ),
        );

    List<String> remoteGrinders(SyncSetup setup) => [
      for (final g in decodeBrewData(setup.dropbox.content).grinders) g.id,
    ];

    testWidgets('alguns segundos depois de uma mudança, envia', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(tester);

      await addGrinder(tester, 'novo');
      await tester.pump(const Duration(seconds: 2));
      expect(remoteGrinders(setup), isNot(contains('novo')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(remoteGrinders(setup), contains('novo'));
    });

    testWidgets('desconectado, a mudança fica só aqui', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncDisconnect);
      await tapText(tester, ptText.syncDisconnect);

      await addGrinder(tester, 'novo');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(remoteGrinders(setup), isNot(contains('novo')));
    });

    testWidgets('ao voltar ao app, recebe e avisa', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      await setup.pump(tester);

      // Outro aparelho acrescentou um moedor.
      final remote = readRemote(setup.dropbox.file!);
      setup.dropbox.put(
        encodeBrewFile(
          remote.changed(
            remote.data.copyWith(
              grinders: [
                ...remote.data.grinders,
                Grinder(id: 'pc', name: 'Do PC', createdAt: DateTime.utc(2026)),
              ],
            ),
            DateTime.utc(2026, 11, 28, 11),
          ),
        ),
      );
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(ptText.syncPulled), findsOneWidget);
      expect(setup.saved.grinders.map((g) => g.id), contains('pc'));
    });

    testWidgets('o aviso em inglês', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      final other = BrewFile.of(shotsData()).changed(
        shotsData().copyWith(grinders: const []),
        DateTime.utc(2026, 11, 28, 11),
      );
      setup.dropbox.put(encodeBrewFile(other));
      await setup.pump(tester, locales: const [english]);

      expect(find.text(enText.syncPulled), findsOneWidget);
      expect(setup.saved.grinders, isEmpty);
    });
  });

  group('correções da revisão (#53)', () {
    testWidgets('com a escolha aberta, voltar ao app não sincroniza', (
      tester,
    ) async {
      final setup = SyncSetup(page: '$home?code=bom&state=s');
      final remote = encodeBrewFile(BrewFile.of(beansData()));
      setup.dropbox.put(remote);
      await setup.sessionStore.write(
        const SyncSession(verifier: 'v', state: 's'),
      );
      await setup.pump(tester);
      expect(find.text(ptText.syncFirstTitle), findsOneWidget);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(setup.dropbox.content, remote);
      expect(setup.saved, shotsData());

      await tapText(tester, ptText.syncFirstUseRemote);
      await tapText(tester, ptText.actionContinue);
      expect(setup.saved.beans.length, beansData().beans.length);
      expect(setup.saved.grinders, beansData().grinders);
    });

    testWidgets('dados do aparelho ilegíveis: o sync não roda', (tester) async {
      final setup = SyncSetup();
      await setup.connected();
      setup.store.raw = '{quebrado';
      await setup.pump(tester, location: Routes.sync);

      await tapText(tester, ptText.syncNow);

      expect(tester.takeException(), isNull);
      expect(
        setup.dropbox.requests.where((r) => r.uri.path.contains('files')),
        isEmpty,
      );
      expect(find.text(ptText.syncErrorUnreadableData), findsNothing);
    });

    testWidgets('dados ilegíveis na volta do login: conecta e espera', (
      tester,
    ) async {
      final setup = SyncSetup(page: '$home?code=bom&state=s');
      setup.store.raw = '{quebrado';
      await setup.sessionStore.write(
        const SyncSession(verifier: 'v', state: 's'),
      );
      await setup.pump(tester);

      expect(tester.takeException(), isNull);
      expect((await setup.sessionStore.read()).connected, isTrue);
      expect(setup.dropbox.content, isNull);
    });

    testWidgets('com o sync ligado, importar avisa que troca o Dropbox', (
      tester,
    ) async {
      final setup = SyncSetup();
      await setup.connected();
      final files = FakeBackupFiles(
        picked: textFile('a.json', encodeBackup(BrewFile.of(beansData()))),
      );
      await pumpFullApp(
        tester,
        store: setup.store,
        location: Routes.settings,
        size: const Size(400, 1200),
        overrides: [
          ...setup.overrides,
          backupFilesProvider.overrideWithValue(files),
        ],
      );

      expect(find.text(ptText.backupImportHintSynced), findsOneWidget);
      await tapText(tester, ptText.backupImport);
      expect(
        find.text(ptText.backupConfirmBodySynced('a.json')),
        findsOneWidget,
      );
      expect(enText.backupImportHintSynced, contains('Dropbox'));
      expect(enText.backupConfirmBodySynced('a.json'), contains('a.json'));
    });
  });

  test('o desenho do convite só repinta quando as cores mudam (#148)', () {
    const art = SyncArtPainter(color: Colors.black, accent: Colors.brown);
    expect(
      art.shouldRepaint(
        const SyncArtPainter(color: Colors.black, accent: Colors.brown),
      ),
      isFalse,
    );
    expect(
      art.shouldRepaint(
        const SyncArtPainter(color: Colors.white, accent: Colors.brown),
      ),
      isTrue,
    );
    expect(
      art.shouldRepaint(
        const SyncArtPainter(color: Colors.black, accent: Colors.white),
      ),
      isTrue,
    );
  });

  group('app do iPhone: o plano B, colando o código (#193)', () {
    /// A janela de login cancelada e o plano B: abrir o Dropbox e colar.
    Future<SyncSetup> connecting(WidgetTester tester) async {
      final setup = SyncSetup(inPage: false);
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);
      await tapText(tester, ptText.syncOpenAgain);
      return setup;
    }

    Future<void> paste(WidgetTester tester, String code) async {
      await tester.enterText(find.byType(TextField), code);
      await tester.pump();
      await tapText(tester, ptText.syncFinishLogin);
    }

    testWidgets('o login abre fora do app, sem volta, e pede o código', (
      tester,
    ) async {
      final setup = await connecting(tester);

      final url = setup.browser.opened.single;
      expect(url.host, 'www.dropbox.com');
      expect(url.queryParameters.containsKey('redirect_uri'), isFalse);
      expect(url.queryParameters.containsKey('state'), isFalse);
      expect((await setup.sessionStore.read()).verifier, isNotNull);
      expect(find.text(ptText.syncPasteCode), findsOneWidget);
      expect(find.text(ptText.syncPasteCodeHelp), findsOneWidget);
      // Sem código, nada a concluir.
      final finish = find.widgetWithText(FilledButton, ptText.syncFinishLogin);
      expect(tester.widget<FilledButton>(finish).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(ptText.syncPasteCode), findsOneWidget);
    });

    testWidgets('o código certo conecta e envia os dados', (tester) async {
      final setup = await connecting(tester);
      final verifier = (await setup.sessionStore.read()).verifier;

      await paste(tester, ' bom ');

      expect(find.text(ptText.syncPasteCode), findsNothing);
      expect(find.text(ptText.syncDropboxOf('Ana B.')), findsOneWidget);
      expect((await setup.sessionStore.read()).refreshToken, 'rt-$verifier');
      expect(setup.browser.replaced, isEmpty);
    });

    testWidgets('pelo teclado também', (tester) async {
      final setup = await connecting(tester);

      await tester.enterText(find.byType(TextField), 'bom');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect((await setup.sessionStore.read()).connected, isTrue);
    });

    testWidgets('código recusado: o motivo, e o código ainda vale', (
      tester,
    ) async {
      final setup = await connecting(tester);

      await paste(tester, 'ruim');

      expect(find.text(ptText.syncFailed), findsOneWidget);
      expect(find.text(ptText.syncPasteCode), findsOneWidget);
      // O verificador fica: dá para colar o certo.
      await paste(tester, 'bom');
      expect((await setup.sessionStore.read()).connected, isTrue);
    });

    testWidgets('abrir de novo e cancelar', (tester) async {
      final setup = await connecting(tester);

      await tapText(tester, ptText.syncOpenAgain);
      expect(setup.browser.opened, hasLength(2));

      await tapText(tester, ptText.syncCancelLogin);
      expect(find.text(ptText.syncPasteCode), findsNothing);
      expect(find.text(ptText.syncConnect), findsOneWidget);
      expect((await setup.sessionStore.read()).verifier, isNull);
    });

    testWidgets('o iOS fechou o app no meio: a tela volta a pedir o código', (
      tester,
    ) async {
      final setup = SyncSetup(inPage: false);
      await setup.sessionStore.write(const SyncSession(verifier: 'v'));
      await setup.pump(tester, location: Routes.sync);

      expect(find.text(ptText.syncPasteCode), findsOneWidget);
    });

    testWidgets('sem login começado neste aparelho, o código não serve', (
      tester,
    ) async {
      final setup = await connecting(tester);
      await setup.sessionStore.write(const SyncSession());

      await paste(tester, 'bom');

      expect(find.text(ptText.syncPasteCode), findsOneWidget);
      expect((await setup.sessionStore.read()).connected, isFalse);
    });

    testWidgets('em inglês', (tester) async {
      final setup = SyncSetup(inPage: false);
      await setup.pump(tester, location: Routes.sync, locales: [english]);
      await tapText(tester, enText.syncConnect);
      expect(
        enText.syncPasteCodeHelp,
        startsWith("Didn't the Dropbox window come back to the app?"),
      );

      expect(find.text('Paste the Dropbox code'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);
      expect(find.text('Open Dropbox again'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('desligado, sem login aberto, a tela convida', (tester) async {
      await SyncSetup(inPage: false).pump(tester, location: Routes.sync);

      expect(find.text(ptText.syncConnect), findsOneWidget);
    });
  });

  group('app do iPhone: o login volta sozinho (#214)', () {
    /// A volta do Dropbox, com o `state` do login que a janela abriu.
    Uri Function(Uri) backWith({String code = 'bom', String? state}) =>
        (url) => Uri.parse('brewdex://oauth').replace(
          queryParameters: {
            'code': code,
            'state': state ?? url.queryParameters['state']!,
          },
        );

    testWidgets('a janela do iOS volta com o código e conecta', (tester) async {
      final setup = SyncSetup(inPage: false);
      setup.browser.back = backWith();
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);

      final (url, scheme) = setup.browser.authenticated.single;
      expect(scheme, 'brewdex');
      expect(url.host, 'www.dropbox.com');
      expect(
        url.queryParameters['redirect_uri'],
        'https://x.github.io/brewdex/oauth.html',
      );
      expect(url.queryParameters['state'], isNotEmpty);
      expect(setup.browser.opened, isEmpty);
      expect(find.text(ptText.syncPasteCode), findsNothing);
      expect(find.text(ptText.syncDropboxOf('Ana B.')), findsOneWidget);
      expect((await setup.sessionStore.read()).connected, isTrue);
    });

    testWidgets('cancelada: o plano B, sem login pendente', (tester) async {
      final setup = SyncSetup(inPage: false);
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);

      expect(find.text(ptText.syncPasteCode), findsOneWidget);
      expect(find.text(ptText.syncPasteCodeHelp), findsOneWidget);
      expect(setup.browser.opened, isEmpty);
      expect((await setup.sessionStore.read()).verifier, isNull);
    });

    testWidgets('sem o endereço do app no build: direto pelo código', (
      tester,
    ) async {
      final setup = SyncSetup(inPage: false)..appUrl = null;
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);

      expect(setup.browser.authenticated, isEmpty);
      final url = setup.browser.opened.single;
      expect(url.queryParameters.containsKey('redirect_uri'), isFalse);
      expect(find.text(ptText.syncPasteCode), findsOneWidget);
    });

    testWidgets('volta sem código: o plano B', (tester) async {
      final setup = SyncSetup(inPage: false);
      setup.browser.back = (_) => Uri.parse('brewdex://oauth');
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);

      expect(find.text(ptText.syncPasteCode), findsOneWidget);
    });

    testWidgets('volta de outro login: recusada, com o motivo', (tester) async {
      final setup = SyncSetup(inPage: false);
      setup.browser.back = backWith(state: 'outro');
      await setup.pump(tester, location: Routes.sync);
      await tapText(tester, ptText.syncConnect);

      expect(find.text(ptText.syncErrorLoginElsewhere), findsOneWidget);
      expect((await setup.sessionStore.read()).connected, isFalse);
    });
  });
}
