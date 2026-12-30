import 'dart:async';
import 'dart:math';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/config/app_url.dart';
import 'package:brewdex/core/config/dropbox.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/sync/data/sync_session.dart';
import 'package:brewdex/features/sync/domain/sync_problem.dart';
import 'package:brewdex/features/sync/presentation/sync_text.dart';
import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/helpers.dart';
import 'sync_page_test.dart' show FakeBrowser, SyncSetup;

void main() {
  test('os padrões: sem App key, a página real e o armazenamento', () {
    final container = createContainer();

    expect(container.read(dropboxAppKeyProvider), isNull);
    expect(container.read(appUrlProvider), isNull);
    expect(container.read(syncAvailableProvider), isFalse);
    expect(container.read(syncDioProvider), isA<Dio>());
    expect(container.read(syncSessionStoreProvider), isA<SyncSessionStore>());
    expect(container.read(deviceStorageProvider), isA<PrefsLocalStore>());
    expect(const Browser().inPage, isFalse);
    expect(const Browser().authenticate, isNotNull);
    const browser = Browser(inPage: true);
    expect(browser.page, Uri.base);
    // Fora do navegador, sair da página não existe.
    expect(browser.open(Uri.base), throwsUnsupportedError);
    expect(() => browser.replace(Uri.base), throwsUnsupportedError);
  });

  test('no app do iPhone, o link abre fora do app (#193)', () async {
    final launched = <(Uri, LaunchMode)>[];
    final browser = Browser(
      inPage: false,
      launch: (url, {mode = LaunchMode.platformDefault}) async {
        launched.add((url, mode));
        return true;
      },
    );
    final url = Uri.parse('https://www.dropbox.com/oauth2/authorize');

    await browser.open(url);
    // Sem barra de endereço: nada a trocar.
    browser.replace(url);

    expect(launched, [(url, LaunchMode.externalApplication)]);
  });

  test('o id do aparelho nasce uma vez e fica', () async {
    final storage = MemoryLocalStore();
    final id = await deviceId(storage, random: Random(1));

    expect(id, hasLength(16));
    expect(await deviceId(storage), id);
    // Sem um Random de teste, o seguro do sistema.
    expect(await deviceId(MemoryLocalStore()), hasLength(16));
  });

  test('sem App key, start não faz nada', () async {
    final container = createContainer();

    await container.read(syncControllerProvider.notifier).start();

    expect(container.read(syncControllerProvider).phase, SyncPhase.off);
  });

  group('conectado', () {
    late SyncSetup setup;
    late ProviderContainer container;

    setUp(() async {
      setup = SyncSetup();
      await setup.connected();
      container = createContainer(
        overrides: [
          localStoreProvider.overrideWithValue(setup.store),
          ...setup.overrides,
        ],
      );
      await container.read(syncControllerProvider.notifier).start();
    });

    SyncController controller() =>
        container.read(syncControllerProvider.notifier);

    test('mudanças de outro aparelho contam como recebidas', () async {
      await controller().sync();
      expect(container.read(syncControllerProvider).pulls, 0);

      final other = BrewFile.of(
        BrewData(
          grinders: [
            Grinder(id: 'g9', name: 'Outro', createdAt: DateTime.utc(2026)),
          ],
        ),
      );
      setup.dropbox.put(
        encodeBrewFile(
          mergeBrewFiles(container.read(brewDataProvider.notifier).file, other),
        ),
      );
      await controller().sync();

      expect(container.read(syncControllerProvider).pulls, 1);
      expect(
        container.read(brewDataProvider).value!.grinders.map((g) => g.id),
        contains('g9'),
      );
    });

    test('um pedido no meio de um sync roda logo depois', () async {
      final first = controller().sync();
      final second = controller().sync();
      await Future.wait([first, second]);

      expect(container.read(syncControllerProvider).phase, SyncPhase.idle);
      expect(setup.dropbox.content, isNotNull);
    });
  });

  test('desconectado, sync não faz nada', () async {
    final setup = SyncSetup();
    final container = createContainer(overrides: setup.overrides);

    await container.read(syncControllerProvider.notifier).sync();

    expect(setup.dropbox.requests, isEmpty);
  });

  group('textos', () {
    final now = DateTime(2026, 11, 28, 10);

    setUpAll(() async {
      await initializeDateFormatting('pt');
      await initializeDateFormatting('en');
    });

    test('quando foi o último sync', () {
      expect(syncWhen(ptText, now, now), ptText.syncJustNow);
      expect(
        syncWhen(ptText, now.subtract(const Duration(minutes: 5)), now),
        'há 5 min',
      );
      expect(
        syncWhen(ptText, DateTime(2026, 11, 28, 8, 5), now),
        'hoje às 08:05',
      );
      expect(
        syncWhen(ptText, DateTime(2026, 11, 25, 8, 5), now),
        '25/11 às 08:05',
      );
      expect(
        syncWhen(enText, DateTime(2026, 11, 25, 8, 5), now),
        '11/25 at 08:05',
      );
    });

    test('o login recusado sem motivo', () {
      expect(
        syncProblemText(ptText, const SyncProblem.loginRefused()),
        ptText.syncErrorLoginRefused,
      );
      expect(
        syncProblemText(ptText, const SyncProblem.loginRefused('')),
        ptText.syncErrorLoginRefused,
      );
      expect(
        syncProblemText(ptText, const SyncProblem.loginElsewhere()),
        ptText.syncErrorLoginElsewhere,
      );
    });

    test('o problema compara pelo tipo e pelo detalhe', () {
      const a = SyncProblem(SyncProblemKind.failed, 'x');
      expect(a, const SyncProblem(SyncProblemKind.failed, 'x'));
      expect(
        a.hashCode,
        const SyncProblem(SyncProblemKind.failed, 'x').hashCode,
      );
      expect(a, isNot(const SyncProblem(SyncProblemKind.failed, 'y')));
      expect(a.toString(), 'SyncProblem(SyncProblemKind.failed, x)');
    });
  });

  test('o relógio do app é o do sync', () {
    final container = createContainer(
      overrides: [clockProvider.overrideWithValue(() => today)],
    );
    expect(container.read(clockProvider)(), today);
    expect(FakeBrowser().page.toString(), 'https://x.github.io/brewdex/');
  });

  group('desconectar no meio de um sync (#53)', () {
    for (final (name, fail) in [('que termina', false), ('que falha', true)]) {
      test('um sync $name não mexe no estado', () async {
        final setup = SyncSetup();
        await setup.connected();
        final container = createContainer(
          overrides: [
            localStoreProvider.overrideWithValue(setup.store),
            ...setup.overrides,
          ],
        );
        final controller = container.read(syncControllerProvider.notifier);
        await controller.start();
        setup.dropbox.beforeUpload = () {
          unawaited(controller.disconnect());
          if (fail) setup.dropbox.revoked = true;
        };
        // Uma mudança para o próximo sync ter o que enviar.
        await container
            .read(brewDataProvider.notifier)
            .change((data) => data.copyWith(grinders: const []));
        if (fail) {
          // Falha no meio: o envio dá conflito e a nova tentativa não tem
          // mais acesso.
          setup.dropbox.beforeUpload = () {
            unawaited(controller.disconnect());
            setup.dropbox
              ..put(const {'schemaVersion': 3})
              ..revoked = true;
          };
        }

        await controller.sync();

        final state = container.read(syncControllerProvider);
        expect(state.phase, SyncPhase.off);
        expect(state.connected, isFalse);
        expect(state.error, isNull);
        expect((await setup.sessionStore.read()).lastSync, isNull);
      });
    }
  });
}
