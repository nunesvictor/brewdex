import 'dart:async';
import 'dart:convert';

import 'package:brewdex/features/local/data/backup_files.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onde o documento fica guardado. Nos testes, um [MemoryLocalStore].
final localStoreProvider = Provider<LocalStore>(
  (ref) => const PrefsLocalStore(),
);

/// Baixar e escolher o arquivo de backup. Nos testes, um falso.
final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const BrowserBackupFiles(),
);

/// Todos os dados do usuário, carregados do aparelho.
final brewDataProvider = AsyncNotifierProvider<BrewDataNotifier, BrewData>(
  BrewDataNotifier.new,
);

class BrewDataNotifier extends AsyncNotifier<BrewData> {
  /// A gravação anterior: as gravações saem uma de cada vez, na ordem, para
  /// uma lenta nunca terminar depois da seguinte e deixar o documento velho.
  Future<void> _lastWrite = Future.value();

  @override
  Future<BrewData> build() async {
    final raw = await ref.watch(localStoreProvider).read();
    if (raw == null) return const BrewData();
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      throw const DataFailure(DataProblem.unreadable);
    }
    return decodeBrewData(json);
  }

  /// Troca todos os dados por [data] (importar um backup). Funciona mesmo
  /// se a leitura dos dados salvos falhou: é o jeito de sair desse estado.
  /// Grava antes de mostrar: se a gravação falhar, nada muda.
  Future<void> replaceAll(BrewData data) async {
    final raw = jsonEncode(encodeBrewData(data));
    final store = ref.read(localStoreProvider);
    final write = _lastWrite.then((_) => store.write(raw));
    _lastWrite = write.then<void>((_) {}, onError: (_) {});
    await write;
    state = AsyncData(data);
  }

  /// Aplica [change] aos dados e grava o documento inteiro.
  ///
  /// Se a leitura falhou (dados ilegíveis ou de uma versão mais nova), o
  /// `await future` repete a falha e nada é gravado: uma falha de leitura
  /// nunca vira "começar do zero" por cima dos dados do usuário.
  Future<void> change(BrewData Function(BrewData data) change) async {
    await future;
    final before = state.requireValue;
    final after = change(before);
    // A tela mostra a mudança na hora, sem esperar a gravação.
    state = AsyncData(after);
    final raw = jsonEncode(encodeBrewData(after));
    final store = ref.read(localStoreProvider);
    final write = _lastWrite.then((_) => store.write(raw));
    _lastWrite = write.then<void>((_) {}, onError: (_) {});
    try {
      await write;
    } on Object {
      // Não gravou: volta ao que estava, se nada mudou depois desta.
      if (identical(state.value, after)) state = AsyncData(before);
      rethrow;
    }
  }
}
