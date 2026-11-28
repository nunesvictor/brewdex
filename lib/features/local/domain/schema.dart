import 'package:brewdex/features/local/domain/brew_data.dart';

/// A versão do formato que este app grava e a maior que ele sabe ler.
/// Sobe quando um campo muda de um jeito que um app antigo leria errado, e
/// ganha uma migração em [migrations].
const currentSchemaVersion = 1;

/// Converte o JSON de uma versão para a seguinte.
typedef Migration = Map<String, dynamic> Function(Map<String, dynamic> json);

/// `migrations[n]` leva o documento da versão `n` para a `n + 1`. Nenhuma
/// ainda: a v1 é a primeira.
const migrations = <int, Migration>{};

/// Por que um documento salvo (ou importado) não pôde ser lido. O domínio
/// não monta texto; a tela traduz o problema.
enum DataProblem {
  /// Não é um documento do BrewDex (JSON quebrado, campos que faltam).
  unreadable,

  /// Veio de uma versão mais nova do app: ler e regravar perderia o que
  /// esta versão não conhece.
  newerVersion,
}

class DataFailure implements Exception {
  const DataFailure(this.problem, {this.version});

  final DataProblem problem;

  /// A `schemaVersion` do documento, quando é [DataProblem.newerVersion].
  final int? version;

  @override
  String toString() => 'DataFailure($problem, version: $version)';
}

/// O documento como JSON, com a versão atual.
Map<String, dynamic> encodeBrewData(BrewData data) => {
  'schemaVersion': currentSchemaVersion,
  ...data.toJson(),
};

/// Lê um documento: confere a versão, migra se for antigo e monta o
/// [BrewData]. Falha com [DataFailure], nunca devolve dados pela metade.
///
/// [current] e [steps] existem para os testes exercitarem uma migração
/// antes de haver uma de verdade.
BrewData decodeBrewData(
  Object? json, {
  int current = currentSchemaVersion,
  Map<int, Migration> steps = migrations,
}) {
  if (json is! Map<String, dynamic>) {
    throw const DataFailure(DataProblem.unreadable);
  }
  final version = json['schemaVersion'];
  if (version is! int || version < 1) {
    throw const DataFailure(DataProblem.unreadable);
  }
  if (version > current) {
    throw DataFailure(DataProblem.newerVersion, version: version);
  }
  var migrated = json;
  for (var v = version; v < current; v++) {
    migrated = steps[v]!(migrated);
  }
  try {
    return BrewData.fromJson(migrated);
  } on Object {
    // Campo obrigatório que falta, tipo errado (TypeError, FormatException
    // de uma data...): tudo é "não é um documento que eu entenda".
    throw const DataFailure(DataProblem.unreadable);
  }
}
