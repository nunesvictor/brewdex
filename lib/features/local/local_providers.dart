import 'dart:async';
import 'dart:convert';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/features/local/data/backup_files.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onde o documento fica guardado. Nos testes, um [MemoryLocalStore].
final localStoreProvider = Provider<LocalStore>(
  (ref) => const PrefsLocalStore(),
);

/// Baixar e escolher o arquivo de backup (a página no PWA, o sistema no
/// app do iPhone). Nos testes, um falso.
final backupFilesProvider = Provider<BackupFiles>(
  (ref) => platformBackupFiles(),
);

/// Todos os dados do usuário, carregados do aparelho.
final brewDataProvider = AsyncNotifierProvider<BrewDataNotifier, BrewData>(
  BrewDataNotifier.new,
);

class BrewDataNotifier extends AsyncNotifier<BrewData> {
  /// A gravação anterior: as gravações saem uma de cada vez, na ordem, para
  /// uma lenta nunca terminar depois da seguinte e deixar o documento velho.
  Future<void> _lastWrite = Future.value();

  /// O documento com os carimbos do sync (#43), ao lado do [state], que tem
  /// só os dados. `null` antes da leitura, ou se ela falhou.
  BrewFile? _file;

  /// O documento atual, com os carimbos: o que o backup exporta e o que o
  /// sync envia. Só depois de os dados carregarem.
  BrewFile get file => _file ?? BrewFile.of(state.requireValue);

  DateTime get _now => ref.read(clockProvider)();

  /// Chamado depois de cada mudança gravada (pelo app, não pelo sync): o
  /// sync automático (#45) agenda um envio. `null` sem sync.
  void Function()? onChanged;

  @override
  Future<BrewData> build() async {
    _file = null;
    final raw = await ref.watch(localStoreProvider).read();
    if (raw == null) {
      _file = const BrewFile(data: BrewData());
      return _file!.data;
    }
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      throw const DataFailure(DataProblem.unreadable);
    }
    _file = decodeBrewFile(json);
    return _file!.data;
  }

  /// Troca todos os dados por [incoming] (importar um backup), como uma
  /// mudança feita agora ([BrewFile.imported], #53): com o sync ligado, o
  /// backup vale em todos os aparelhos. Funciona mesmo se a leitura dos dados
  /// salvos falhou: é o jeito de sair desse estado. Grava antes de mostrar:
  /// se a gravação falhar, nada muda.
  Future<void> replaceFile(BrewFile incoming) async {
    final next = _file?.imported(incoming, _now) ?? incoming;
    await _write(next);
    _file = next;
    state = AsyncData(next.data);
  }

  /// O sync (#44): junta [remote] aos dados daqui ([merge]) ou troca os
  /// daqui por ele ("usar só os do Dropbox"). As telas se atualizam.
  ///
  /// A memória muda antes de gravar, como em [change] (#53): uma mudança do
  /// app durante a gravação parte destes dados, e não dos de antes.
  Future<void> applyRemote(BrewFile remote, {required bool merge}) async {
    await future;
    final current = file;
    final next = merge
        ? mergeBrewFiles(current, remote)
        : current.replacedBy(remote, _now);
    _file = next;
    state = AsyncData(next.data);
    await _write(next);
  }

  /// O sync (#44): anota que [device] sincronizou em [at]. A memória muda
  /// antes de gravar, como em [applyRemote].
  Future<void> markSynced(String device, DateTime at) async {
    await future;
    final next = file.synced(device, at);
    _file = next;
    await _write(next);
  }

  /// [replaceFile] com dados sem histórico.
  Future<void> replaceAll(BrewData data) => replaceFile(BrewFile.of(data));

  Future<void> _write(BrewFile file) {
    final raw = jsonEncode(encodeBrewFile(file));
    final store = ref.read(localStoreProvider);
    final write = _lastWrite.then((_) => store.write(raw));
    _lastWrite = write.then<void>((_) {}, onError: (_) {});
    return write;
  }

  /// Aplica [change] aos dados e grava o documento inteiro.
  ///
  /// Se a leitura falhou (dados ilegíveis ou de uma versão mais nova), o
  /// `await future` repete a falha e nada é gravado: uma falha de leitura
  /// nunca vira "começar do zero" por cima dos dados do usuário.
  Future<void> change(BrewData Function(BrewData data) change) async {
    await future;
    final beforeFile = file;
    final before = beforeFile.data;
    final after = change(before);
    // A gravação carimba o que mudou e marca o que sumiu (#43).
    final afterFile = beforeFile.changed(after, _now);
    // A tela mostra a mudança na hora, sem esperar a gravação.
    _file = afterFile;
    state = AsyncData(after);
    try {
      await _write(afterFile);
      onChanged?.call();
    } on Object {
      // Não gravou: volta ao que estava, se nada mudou depois desta.
      if (identical(state.value, after)) {
        _file = beforeFile;
        state = AsyncData(before);
      }
      rethrow;
    }
  }
}
