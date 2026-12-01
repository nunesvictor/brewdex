import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';

/// Datas por tipo de registro e id: `{"shots": {"s1": "2026-12-01T…Z"}}`.
typedef Stamps = Map<String, Map<String, String>>;

/// O documento salvo como o sync o vê (#43): os [data] do app e, ao lado,
/// quando cada registro mudou ([updatedAt]), o que foi apagado ([deleted])
/// e quando cada aparelho sincronizou ([devices], usado pela #45).
///
/// Os carimbos ficam aqui, e não nos modelos: as regras do app (criar uma
/// extração, arquivar um grão) não sabem deles. É a gravação que compara o
/// antes e o depois e carimba ([changed]), como o `LocalStore` do iShinyDex.
class BrewFile {
  const BrewFile({
    required this.data,
    this.updatedAt = const {},
    this.deleted = const {},
    this.devices = const {},
  });

  /// Um documento sem histórico: cada registro "mudou" quando foi criado.
  factory BrewFile.of(BrewData data) => BrewFile(
    data: data,
    updatedAt: {for (final kind in _kinds) kind.key: kind.createdStamps(data)},
  );

  /// Lê o JSON (já migrado para a versão atual). O `updatedAt` que falta
  /// vale o `createdAt`. Falha como o `BrewData.fromJson`.
  factory BrewFile.fromJson(Map<String, dynamic> json) {
    final data = BrewData.fromJson(json);
    final updatedAt = <String, Map<String, String>>{};
    for (final kind in _kinds) {
      final stamps = kind.createdStamps(data);
      for (final item in (json[kind.key] as List?) ?? const []) {
        final record = item as Map<String, dynamic>;
        if (record['updatedAt'] case final String at) {
          stamps[record['id'] as String] = _iso(DateTime.parse(at));
        }
      }
      updatedAt[kind.key] = stamps;
    }
    return BrewFile(
      data: data,
      updatedAt: updatedAt,
      deleted: _readStamps(json['deleted']),
      devices: {
        for (final MapEntry(:key, :value)
            in ((json['devices'] as Map<String, dynamic>?) ?? const {}).entries)
          key: _iso(DateTime.parse(value as String)),
      },
    );
  }

  final BrewData data;
  final Stamps updatedAt;
  final Stamps deleted;
  final Map<String, String> devices;

  /// O JSON gravado: cada registro com o seu `updatedAt`, e as exclusões e
  /// os aparelhos ao lado. Sem a `schemaVersion` (ver `encodeBrewFile`).
  Map<String, dynamic> toJson() => {
    for (final kind in _kinds)
      kind.key: [
        for (final record in kind.records(data))
          {...kind.toJson(record), 'updatedAt': stampOf(kind.key, record)},
      ],
    'deleted': deleted,
    'devices': devices,
  };

  /// Quando o registro mudou pela última vez (o `createdAt`, sem carimbo).
  String stampOf(String key, Object record) {
    final kind = _kinds.firstWhere((k) => k.key == key);
    return updatedAt[key]?[kind.id(record)] ?? _iso(kind.createdAt(record));
  }

  /// Este documento depois de o app trocar os dados por [after], em [now]:
  /// o registro novo ou diferente ganha [now]; o igual mantém a data; o que
  /// sumiu vira uma marca em [deleted]; o que voltou perde a marca.
  BrewFile changed(BrewData after, DateTime now) {
    final at = _iso(now);
    final updated = <String, Map<String, String>>{};
    final gone = _copy(deleted);
    for (final kind in _kinds) {
      final before = {for (final r in kind.records(data)) kind.id(r): r};
      final stamps = <String, String>{};
      for (final record in kind.records(after)) {
        final id = kind.id(record);
        final old = before.remove(id);
        stamps[id] = old == record ? stampOf(kind.key, old!) : at;
        gone[kind.key]?.remove(id);
      }
      for (final id in before.keys) {
        (gone[kind.key] ??= {})[id] = at;
      }
      updated[kind.key] = stamps;
    }
    return BrewFile(
      data: after,
      updatedAt: updated,
      deleted: _dropEmpty(gone),
      devices: devices,
    );
  }

  /// Este documento trocado por [incoming] (importar um backup, ou "usar só
  /// os do Dropbox"): fica o [incoming], com os carimbos dele; o que só
  /// existia aqui vira exclusão em [now], para um sync não o trazer de volta.
  BrewFile replacedBy(BrewFile incoming, DateTime now) {
    final gone = _copy(incoming.deleted);
    for (final kind in _kinds) {
      final kept = {for (final r in kind.records(incoming.data)) kind.id(r)};
      for (final record in kind.records(data)) {
        final id = kind.id(record);
        if (!kept.contains(id)) (gone[kind.key] ??= {})[id] = _iso(now);
      }
    }
    return BrewFile(
      data: incoming.data,
      updatedAt: incoming.updatedAt,
      deleted: _dropEmpty(gone),
      devices: {...devices, ...incoming.devices},
    );
  }

  /// Este documento com o aparelho [device] sincronizado em [at] (#44).
  BrewFile synced(String device, DateTime at) => BrewFile(
    data: data,
    updatedAt: updatedAt,
    deleted: deleted,
    devices: {...devices, device: _iso(at)},
  );
}

/// Junta dois documentos (#43): de cada registro, a versão mais recente;
/// uma exclusão mais nova que a última mudança do registro o apaga, e uma
/// mudança depois da exclusão o mantém. A ordem segue a de [a], com os
/// registros que só [b] tem no fim.
BrewFile mergeBrewFiles(BrewFile a, BrewFile b) {
  var data = const BrewData();
  final updatedAt = <String, Map<String, String>>{};
  final deleted = <String, Map<String, String>>{};
  for (final kind in _kinds) {
    final fromA = {for (final r in kind.records(a.data)) kind.id(r): r};
    final fromB = {for (final r in kind.records(b.data)) kind.id(r): r};
    final ids = {
      ...fromA.keys,
      ...fromB.keys,
      ...?a.deleted[kind.key]?.keys,
      ...?b.deleted[kind.key]?.keys,
    };
    final records = <Object>[];
    final stamps = <String, String>{};
    final gone = <String, String>{};
    for (final id in ids) {
      final ra = fromA[id];
      final rb = fromB[id];
      final ta = ra == null ? null : a.stampOf(kind.key, ra);
      final tb = rb == null ? null : b.stampOf(kind.key, rb);
      final (record, stamp) = switch ((ta, tb)) {
        (null, null) => (null, null),
        (final t?, null) => (ra, t),
        (null, final t?) => (rb, t),
        (final x?, final y?) =>
          _later(y, x) || (y == x && _tieBreak(kind, rb!, ra!))
              ? (rb, y)
              : (ra, x),
      };
      final removed = _latest(
        a.deleted[kind.key]?[id],
        b.deleted[kind.key]?[id],
      );
      if ((record, stamp) case (final r?, final t?)
          when removed == null || _later(t, removed)) {
        records.add(r);
        stamps[id] = t;
      } else if (removed != null) {
        gone[id] = removed;
      }
    }
    data = kind.withRecords(data, records);
    updatedAt[kind.key] = stamps;
    if (gone.isNotEmpty) deleted[kind.key] = gone;
  }
  final devices = {...a.devices};
  for (final MapEntry(:key, :value) in b.devices.entries) {
    devices[key] = _latest(devices[key], value)!;
  }
  return BrewFile(
    data: data,
    updatedAt: updatedAt,
    deleted: deleted,
    devices: devices,
  );
}

/// Um tipo de registro, para as contas acima valerem para os três.
class _Kind<T extends Object> {
  const _Kind({
    required this.key,
    required this.all,
    required this.idOf,
    required this.createdAtOf,
    required this.toJsonOf,
    required this.put,
  });

  final String key;
  final List<T> Function(BrewData data) all;
  final String Function(T record) idOf;
  final DateTime Function(T record) createdAtOf;
  final Map<String, dynamic> Function(T record) toJsonOf;
  final BrewData Function(BrewData data, List<T> records) put;

  List<Object> records(BrewData data) => all(data);
  String id(Object record) => idOf(record as T);
  DateTime createdAt(Object record) => createdAtOf(record as T);
  Map<String, dynamic> toJson(Object record) => toJsonOf(record as T);
  BrewData withRecords(BrewData data, List<Object> records) =>
      put(data, records.cast<T>());

  Map<String, String> createdStamps(BrewData data) => {
    for (final record in all(data)) idOf(record): _iso(createdAtOf(record)),
  };
}

final _kinds = <_Kind>[
  _Kind<Grinder>(
    key: 'grinders',
    all: (d) => d.grinders,
    idOf: (r) => r.id,
    createdAtOf: (r) => r.createdAt,
    toJsonOf: (r) => r.toJson(),
    put: (d, r) => d.copyWith(grinders: r),
  ),
  _Kind<Bean>(
    key: 'beans',
    all: (d) => d.beans,
    idOf: (r) => r.id,
    createdAtOf: (r) => r.createdAt,
    toJsonOf: (r) => r.toJson(),
    put: (d, r) => d.copyWith(beans: r),
  ),
  _Kind<Shot>(
    key: 'shots',
    all: (d) => d.shots,
    idOf: (r) => r.id,
    createdAtOf: (r) => r.createdAt,
    toJsonOf: (r) => r.toJson(),
    put: (d, r) => d.copyWith(shots: r),
  ),
];

/// A data como gravada: ISO 8601 em UTC.
String _iso(DateTime at) => at.toUtc().toIso8601String();

/// [a] é depois de [b]?
bool _later(String a, String b) => DateTime.parse(a).isAfter(DateTime.parse(b));

String? _latest(String? a, String? b) => switch ((a, b)) {
  (final x?, final y?) => _later(y, x) ? y : x,
  _ => a ?? b,
};

/// Mesma data nos dois lados com conteúdos diferentes (raro): os dois
/// aparelhos escolhem o mesmo, para não trocarem de versão a cada sync.
bool _tieBreak(_Kind kind, Object b, Object a) =>
    kind.toJson(b).toString().compareTo(kind.toJson(a).toString()) > 0;

Stamps _readStamps(Object? json) => {
  for (final MapEntry(:key, :value)
      in ((json as Map<String, dynamic>?) ?? const {}).entries)
    key: {
      for (final MapEntry(key: id, value: at)
          in (value as Map<String, dynamic>).entries)
        id: _iso(DateTime.parse(at as String)),
    },
};

Stamps _copy(Stamps stamps) => {
  for (final MapEntry(:key, :value) in stamps.entries) key: {...value},
};

Stamps _dropEmpty(Stamps stamps) => {
  for (final MapEntry(:key, :value) in stamps.entries)
    if (value.isNotEmpty) key: value,
};
