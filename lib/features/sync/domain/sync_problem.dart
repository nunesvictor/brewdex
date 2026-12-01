import 'package:flutter/foundation.dart';

/// Por que o sync não andou. O domínio não monta texto: a tela traduz
/// (`sync_text.dart`). Como o `Problem` do iShinyDex, só com o que o sync
/// do BrewDex usa.
enum SyncProblemKind {
  /// O acesso ao Dropbox expirou ou foi revogado: conectar de novo.
  accessExpired,

  /// Sem internet, ou o Dropbox fora do ar: tenta na próxima vez.
  offline,

  /// A pessoa recusou o acesso na página do Dropbox ([SyncProblem.detail]
  /// traz o motivo, se o Dropbox mandou).
  loginRefused,

  /// A volta do login não confere com um login começado neste aparelho.
  loginElsewhere,

  /// O arquivo no Dropbox é de uma versão mais nova do app.
  newerData,

  /// O arquivo no Dropbox não é um documento do BrewDex.
  unreadableData,

  /// Qualquer outra resposta inesperada ([SyncProblem.detail]).
  failed,
}

@immutable
class SyncProblem {
  const SyncProblem(this.kind, [this.detail]);

  const SyncProblem.loginRefused([this.detail])
    : kind = SyncProblemKind.loginRefused;

  const SyncProblem.loginElsewhere()
    : kind = SyncProblemKind.loginElsewhere,
      detail = null;

  final SyncProblemKind kind;
  final String? detail;

  @override
  bool operator ==(Object other) =>
      other is SyncProblem && other.kind == kind && other.detail == detail;

  @override
  int get hashCode => Object.hash(kind, detail);

  @override
  String toString() => 'SyncProblem($kind, $detail)';
}
