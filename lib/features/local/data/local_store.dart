import 'package:shared_preferences/shared_preferences.dart';

/// Onde o documento (em JSON) fica guardado no aparelho.
abstract interface class LocalStore {
  /// O documento salvo, ou `null` num aparelho novo.
  Future<String?> read();

  Future<void> write(String raw);
}

/// O `shared_preferences`: no navegador, o `localStorage`.
class PrefsLocalStore implements LocalStore {
  const PrefsLocalStore();

  static const key = 'brewdex.data';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String raw) async {
    if (!await (await SharedPreferences.getInstance()).setString(key, raw)) {
      throw StateError('O navegador recusou gravar os dados.');
    }
  }
}

/// Em memória, para os testes.
class MemoryLocalStore implements LocalStore {
  MemoryLocalStore([this.raw]);

  String? raw;

  /// Quantas vezes gravou.
  int writes = 0;

  @override
  Future<String?> read() async => raw;

  @override
  Future<void> write(String raw) async {
    writes++;
    this.raw = raw;
  }
}
