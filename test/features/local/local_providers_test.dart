import 'dart:async';
import 'dart:convert';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/helpers.dart';

/// Um armazenamento que segura cada gravação até o teste liberar, e pode
/// falhar.
class ControlledStore implements LocalStore {
  ControlledStore([this.raw]);

  String? raw;
  final pending = <(String, Completer<void>)>[];
  bool fail = false;

  @override
  Future<String?> read() async => raw;

  @override
  Future<void> write(String raw) {
    if (fail) return Future.error(StateError('disco cheio'));
    final done = Completer<void>();
    pending.add((raw, done));
    return done.future.then((_) => this.raw = raw);
  }
}

final grinder = Grinder(
  id: 'g1',
  name: 'K6',
  createdAt: DateTime.utc(2026, 11, 28),
);

/// "Agora" nos testes dos carimbos (#43).
final now = DateTime.utc(2026, 12, 1, 9);

ProviderContainer containerWith(LocalStore store) => createContainer(
  overrides: [
    localStoreProvider.overrideWithValue(store),
    clockProvider.overrideWithValue(() => now),
  ],
);

/// O documento gravado, com os carimbos.
BrewFile savedFile(String raw) => decodeBrewFile(jsonDecode(raw));

BrewData addGrinder(BrewData data) =>
    data.copyWith(grinders: [...data.grinders, grinder]);

void main() {
  test('o armazenamento padrão é o do aparelho', () {
    expect(createContainer().read(localStoreProvider), isA<PrefsLocalStore>());
  });

  test('aparelho novo: dados vazios', () async {
    final container = containerWith(MemoryLocalStore());

    expect(await container.read(brewDataProvider.future), const BrewData());
  });

  test('carrega o documento salvo', () async {
    final saved = jsonEncode(encodeBrewData(BrewData(grinders: [grinder])));
    final container = containerWith(MemoryLocalStore(saved));

    final data = await container.read(brewDataProvider.future);

    expect(data.grinders, [grinder]);
  });

  test('grava cada mudança, com a versão do formato', () async {
    final store = MemoryLocalStore();
    final container = containerWith(store);

    await container.read(brewDataProvider.notifier).change(addGrinder);

    expect(container.read(brewDataProvider).value?.grinders, [grinder]);
    final saved = jsonDecode(store.raw!) as Map<String, dynamic>;
    expect(saved['schemaVersion'], currentSchemaVersion);
    expect(decodeBrewData(saved).grinders, [grinder]);
  });

  for (final (name, raw, problem) in [
    ('JSON quebrado', '{"schemaVer', DataProblem.unreadable),
    ('versão mais nova', '{"schemaVersion":99}', DataProblem.newerVersion),
  ]) {
    test('$name: a leitura falha e nada é gravado por cima', () async {
      final store = MemoryLocalStore(raw);
      final container = containerWith(store);

      await expectLater(
        container.read(brewDataProvider.future),
        throwsA(
          isA<DataFailure>().having((f) => f.problem, 'problem', problem),
        ),
      );
      await expectLater(
        container.read(brewDataProvider.notifier).change(addGrinder),
        throwsA(isA<DataFailure>()),
      );
      expect(store.raw, raw);
      expect(store.writes, 0);
    });
  }

  test('mostra a mudança na hora, antes de terminar de gravar', () async {
    final store = ControlledStore();
    final container = containerWith(store);
    await container.read(brewDataProvider.future);

    final saving = container.read(brewDataProvider.notifier).change(addGrinder);
    await pumpEventQueue();

    expect(container.read(brewDataProvider).value?.grinders, [grinder]);
    expect(store.raw, isNull);
    store.pending.single.$2.complete();
    await saving;
    expect(store.raw, isNotNull);
  });

  test('as gravações saem na ordem, uma de cada vez', () async {
    final store = ControlledStore();
    final container = containerWith(store);
    final notifier = container.read(brewDataProvider.notifier);
    await container.read(brewDataProvider.future);

    final first = notifier.change(addGrinder);
    final second = notifier.change((data) => data.copyWith(grinders: const []));
    await pumpEventQueue();

    // A segunda só começa depois da primeira.
    expect(store.pending, hasLength(1));
    store.pending[0].$2.complete();
    await first;
    await pumpEventQueue();
    expect(store.pending, hasLength(2));
    store.pending[1].$2.complete();
    await second;

    expect(decodeBrewData(jsonDecode(store.raw!)).grinders, isEmpty);
  });

  test('gravação que falha volta os dados ao que estavam', () async {
    final store = ControlledStore()..fail = true;
    final container = containerWith(store);
    await container.read(brewDataProvider.future);

    await expectLater(
      container.read(brewDataProvider.notifier).change(addGrinder),
      throwsA(isA<StateError>()),
    );

    expect(container.read(brewDataProvider).value, const BrewData());
    expect(
      container.read(brewDataProvider.notifier).file.data.grinders,
      isEmpty,
    );
    // A próxima gravação não fica presa na que falhou.
    store.fail = false;
    final next = container.read(brewDataProvider.notifier).change(addGrinder);
    await pumpEventQueue();
    store.pending.single.$2.complete();
    await next;
    expect(container.read(brewDataProvider).value?.grinders, [grinder]);
  });

  test('falha antiga não desfaz uma mudança que veio depois', () async {
    final store = ControlledStore();
    final container = containerWith(store);
    final notifier = container.read(brewDataProvider.notifier);
    await container.read(brewDataProvider.future);

    final first = notifier.change(addGrinder);
    await pumpEventQueue();
    final second = notifier.change((data) => data.copyWith(grinders: const []));
    await pumpEventQueue();
    store.pending[0].$2.completeError(StateError('disco cheio'));

    await expectLater(first, throwsA(isA<StateError>()));
    // A segunda mudança continua na tela e é gravada.
    expect(container.read(brewDataProvider).value?.grinders, isEmpty);
    await pumpEventQueue();
    store.pending[1].$2.complete();
    await second;
    expect(decodeBrewData(jsonDecode(store.raw!)).grinders, isEmpty);
  });

  group('substituir tudo (importar)', () {
    test('grava e mostra os dados novos', () async {
      final store = MemoryLocalStore();
      final container = containerWith(store);
      await container.read(brewDataProvider.future);

      await container
          .read(brewDataProvider.notifier)
          .replaceAll(BrewData(grinders: [grinder]));

      expect(container.read(brewDataProvider).value?.grinders, [grinder]);
      expect(decodeBrewData(jsonDecode(store.raw!)).grinders, [grinder]);
    });

    test('funciona mesmo com os dados salvos ilegíveis', () async {
      final store = MemoryLocalStore('{quebrado');
      final container = containerWith(store);
      await expectLater(
        container.read(brewDataProvider.future),
        throwsA(isA<DataFailure>()),
      );

      await container
          .read(brewDataProvider.notifier)
          .replaceAll(BrewData(grinders: [grinder]));

      expect(container.read(brewDataProvider).value?.grinders, [grinder]);
    });

    test('se a gravação falhar, nada muda', () async {
      final store = ControlledStore()..fail = true;
      final container = containerWith(store);
      await container.read(brewDataProvider.future);

      await expectLater(
        container
            .read(brewDataProvider.notifier)
            .replaceAll(BrewData(grinders: [grinder])),
        throwsA(isA<StateError>()),
      );

      expect(container.read(brewDataProvider).value, const BrewData());
    });
  });

  group('carimbos do sync (#43)', () {
    test('a mudança carimba o registro com a hora do app', () async {
      final store = MemoryLocalStore();
      final container = containerWith(store);
      await container.read(brewDataProvider.future);

      await container.read(brewDataProvider.notifier).change(addGrinder);

      expect(savedFile(store.raw!).updatedAt['grinders'], {
        'g1': now.toIso8601String(),
      });
      expect(
        container.read(brewDataProvider.notifier).file.updatedAt['grinders'],
        {'g1': now.toIso8601String()},
      );
    });

    test('apagar deixa a marca de exclusão', () async {
      final store = storeWith(BrewData(grinders: [grinder]));
      final container = containerWith(store);
      await container.read(brewDataProvider.future);

      await container
          .read(brewDataProvider.notifier)
          .change((data) => data.copyWith(grinders: const []));

      expect(savedFile(store.raw!).deleted, {
        'grinders': {'g1': now.toIso8601String()},
      });
    });

    test('os carimbos salvos voltam na leitura', () async {
      final file = BrewFile.of(const BrewData())
          .changed(BrewData(grinders: [grinder]), DateTime.utc(2026, 11, 30));
      final container = containerWith(
        MemoryLocalStore(jsonEncode(encodeBrewFile(file))),
      );
      await container.read(brewDataProvider.future);

      expect(
        container.read(brewDataProvider.notifier).file.updatedAt,
        file.updatedAt,
      );
    });

    test('importar marca como apagado o que só havia aqui', () async {
      final store = storeWith(BrewData(grinders: [grinder]));
      final container = containerWith(store);
      await container.read(brewDataProvider.future);

      await container
          .read(brewDataProvider.notifier)
          .replaceFile(const BrewFile(data: BrewData()));

      expect(savedFile(store.raw!).deleted, {
        'grinders': {'g1': now.toIso8601String()},
      });
    });
  });

  group('sync: a memória muda antes de gravar (#53)', () {
    test('uma mudança durante a gravação do sync não se perde', () async {
      final store = ControlledStore();
      final container = containerWith(store);
      final notifier = container.read(brewDataProvider.notifier);
      await container.read(brewDataProvider.future);
      final remote = BrewFile.of(BrewData(grinders: [grinder]));

      final applying = notifier.applyRemote(remote, merge: true);
      await pumpEventQueue();
      // A gravação do sync ainda não terminou, e a tela já mostra o moedor.
      expect(container.read(brewDataProvider).value?.grinders, [grinder]);
      final changing = notifier.change(
        (data) => data.copyWith(grinders: [...data.grinders, grinder2]),
      );
      final syncing = notifier.markSynced('aparelho', now);
      // As gravações saem uma de cada vez: libera cada uma quando chega.
      var finished = false;
      final all = Future.wait([applying, changing, syncing])
          .whenComplete(() => finished = true);
      while (!finished) {
        await pumpEventQueue();
        for (final (_, done) in store.pending) {
          if (!done.isCompleted) done.complete();
        }
      }
      await all;

      expect(notifier.file.data.grinders, [grinder, grinder2]);
      expect(notifier.file.devices, {'aparelho': now.toIso8601String()});
      expect(savedFile(store.raw!).data.grinders, [grinder, grinder2]);
    });
  });
}

final grinder2 = Grinder(
  id: 'g2',
  name: 'Comandante',
  createdAt: DateTime.utc(2026, 11, 28),
);
