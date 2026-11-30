import 'package:brewdex/features/local/domain/brew_data.dart';

/// A versão do formato que este app grava e a maior que ele sabe ler.
/// Sobe quando um campo muda de um jeito que um app antigo leria errado, e
/// ganha uma migração em [migrations].
///
/// - **1** (v0.1.0): grãos, moedores e extrações.
/// - **2** (v0.2.0): campos opcionais novos no grão (data de abertura, #30)
///   e, antes da release, os dos itens #32 e #33. Um app da v0.1 leria o
///   documento, descartaria esses campos ao regravar e apagaria os dados;
///   com o 2, ele recusa o arquivo.
const currentSchemaVersion = 2;

/// Converte o JSON de uma versão para a seguinte.
typedef Migration = Map<String, dynamic> Function(Map<String, dynamic> json);

/// `migrations[n]` leva o documento da versão `n` para a `n + 1`.
const migrations = <int, Migration>{1: _v1ToV2};

/// Da 1 para a 2: os campos novos são opcionais, e ausente já é vazio.
/// Nada a converter; a migração existe para a versão subir.
Map<String, dynamic> _v1ToV2(Map<String, dynamic> json) => json;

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
