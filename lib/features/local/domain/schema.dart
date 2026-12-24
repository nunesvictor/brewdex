import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';

/// A versão do formato que este app grava e a maior que ele sabe ler.
/// Sobe quando um campo muda de um jeito que um app antigo leria errado, e
/// ganha uma migração em [migrations].
///
/// - **1** (v0.1.0): grãos, moedores e extrações.
/// - **2** (v0.2.0): campos opcionais novos no grão (data de abertura, #30)
///   e, antes da release, os dos itens #32 e #33. Um app da v0.1 leria o
///   documento, descartaria esses campos ao regravar e apagaria os dados;
///   com o 2, ele recusa o arquivo.
/// - **3** (v0.3.0): para o sync (#43), cada registro com o `updatedAt`, e
///   as exclusões (`deleted`), os aparelhos (`devices`) e a chegada das
///   exclusões ao Dropbox (`arrived`, #45) ao lado. Um app da
///   v0.2 descartaria as marcas, e o sync traria de volta o que foi apagado.
/// - **4** (v0.4.0): o coado (#62). A extração pode ser `pourOver` e o tempo
///   fica opcional; a referência do grão vira uma por método
///   (`references`); o grão ganha `ground`. Um app da v0.3 descartaria as
///   referências e leria o coado como espresso.
/// - **5** (v0.5.0): a degustação (#75). A extração ganha os sabores
///   (`flavors`) e acidez, doçura, amargor e corpo; o grão, as notas do
///   pacote (`packNotes`). Um app da v0.4 descartaria tudo isso ao regravar.
/// - **6** (v0.7.0): a bebida com leite (#93). Os leites cadastrados
///   (`milks`) e, na extração, `drink`, `milkId`, `milkAmount`, `milkUnit` e
///   `foam`. Um app da v0.6 descartaria os leites e a bebida ao regravar.
/// - **7** (v0.8.0): a torra do grão (`roastLevel`, #103) e o pacote
///   anterior do mesmo café (`previousBeanId`, #106). Um app da v0.7
///   descartaria os dois ao regravar.
/// - **8** (v0.8.2): o leite ganha `lactoseFree` (#118), e "sem lactose"
///   deixa de ser um tipo. Um app da v0.8.1 leria o leite sem lactose sem
///   tipo e descartaria o campo ao regravar.
/// - **9** (v0.9.0): o estilo do espresso (`style`, #131) e as bebidas com
///   água (`waterMl` e as bebidas novas, #132). Um app da v0.8 leria a
///   bebida nova como "sem bebida" e descartaria tudo isso ao regravar.
/// - **10** (v1.0.0): a prensa francesa (`frenchPress`, #138), o terceiro
///   método. Um app da v0.9 não conhece o método e não conseguiria ler a
///   extração.
const currentSchemaVersion = 10;

/// Converte o JSON de uma versão para a seguinte.
typedef Migration = Map<String, dynamic> Function(Map<String, dynamic> json);

/// `migrations[n]` leva o documento da versão `n` para a `n + 1`.
const migrations = <int, Migration>{
  1: _v1ToV2,
  2: _v2ToV3,
  3: _v3ToV4,
  4: _v4ToV5,
  5: _v5ToV6,
  6: _v6ToV7,
  7: _v7ToV8,
  8: _v8ToV9,
  9: _v9ToV10,
};

/// Da 1 para a 2: os campos novos são opcionais, e ausente já é vazio.
/// Nada a converter; a migração existe para a versão subir.
Map<String, dynamic> _v1ToV2(Map<String, dynamic> json) => json;

/// Da 2 para a 3: sem histórico, cada registro mudou quando foi criado (o
/// `updatedAt` que falta vale o `createdAt`, na leitura do `BrewFile`), sem
/// exclusões nem aparelhos.
Map<String, dynamic> _v2ToV3(Map<String, dynamic> json) => {
  ...json,
  'deleted': <String, dynamic>{},
  'devices': <String, dynamic>{},
  'arrived': <String, dynamic>{},
};

/// Da 3 para a 4: a referência de cada grão, que até aqui só podia ser de
/// espresso, vira a referência do espresso.
Map<String, dynamic> _v3ToV4(Map<String, dynamic> json) => {
  ...json,
  'beans': [
    for (final bean in (json['beans'] as List?) ?? const [])
      if (bean case final Map<String, dynamic> b)
        {
          for (final MapEntry(:key, :value) in b.entries)
            if (key != 'referenceShotId') key: value,
          'references': {
            if (b['referenceShotId'] case final String id) 'espresso': id,
          },
        }
      else
        bean,
  ],
};

/// Da 4 para a 5: os campos novos começam vazios. Nada a converter; a
/// migração existe para a versão subir.
Map<String, dynamic> _v4ToV5(Map<String, dynamic> json) => json;

/// Da 5 para a 6: sem leites nem bebidas, e ausente já é vazio. Nada a
/// converter; a migração existe para a versão subir.
Map<String, dynamic> _v5ToV6(Map<String, dynamic> json) => json;

/// Da 6 para a 7: sem torra nem pacote anterior, e ausente já é vazio.
/// Nada a converter; a migração existe para a versão subir.
Map<String, dynamic> _v6ToV7(Map<String, dynamic> json) => json;

/// Da 7 para a 8: o leite "sem lactose" (que era um tipo) fica com
/// `lactoseFree` e sem tipo: não dá para saber se era integral (#118).
Map<String, dynamic> _v7ToV8(Map<String, dynamic> json) => {
  ...json,
  'milks': [
    for (final milk in (json['milks'] as List?) ?? const [])
      if (milk case {'kind': 'lactoseFree'} && final Map<String, dynamic> m)
        {
          for (final MapEntry(:key, :value) in m.entries)
            if (key != 'kind') key: value,
          'lactoseFree': true,
        }
      else
        milk,
  ],
};

/// Da 8 para a 9: sem estilo é o normal, e sem bebida com água, nada.
/// Nada a converter; a migração existe para a versão subir.
Map<String, dynamic> _v8ToV9(Map<String, dynamic> json) => json;

/// Da 9 para a 10: ninguém tinha prensa ainda. Nada a converter; a
/// migração existe para a versão subir.
Map<String, dynamic> _v9ToV10(Map<String, dynamic> json) => json;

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
Map<String, dynamic> encodeBrewFile(BrewFile file) => {
  'schemaVersion': currentSchemaVersion,
  ...file.toJson(),
};

/// Só os dados, sem histórico ([BrewFile.of]).
Map<String, dynamic> encodeBrewData(BrewData data) =>
    encodeBrewFile(BrewFile.of(data));

/// Só os dados de um documento ([decodeBrewFile]).
BrewData decodeBrewData(
  Object? json, {
  int current = currentSchemaVersion,
  Map<int, Migration> steps = migrations,
}) => decodeBrewFile(json, current: current, steps: steps).data;

/// Lê um documento: confere a versão, migra se for antigo e monta o
/// [BrewFile]. Falha com [DataFailure], nunca devolve dados pela metade.
///
/// [current] e [steps] existem para os testes exercitarem uma migração
/// qualquer.
BrewFile decodeBrewFile(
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
  try {
    var migrated = json;
    for (var v = version; v < current; v++) {
      migrated = steps[v]!(migrated);
    }
    return BrewFile.fromJson(migrated);
  } on Object {
    // Campo obrigatório que falta, tipo errado (TypeError, FormatException
    // de uma data...): tudo é "não é um documento que eu entenda".
    throw const DataFailure(DataProblem.unreadable);
  }
}
