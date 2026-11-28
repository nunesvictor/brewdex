import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As ações sobre os moedores. Cada uma muda o documento e grava; as regras
/// moram em `grinder_rules.dart`, testáveis sem tela.
final grinderActionsProvider = Provider<GrinderActions>(GrinderActions.new);

class GrinderActions {
  GrinderActions(this._ref);

  final Ref _ref;

  BrewDataNotifier get _data => _ref.read(brewDataProvider.notifier);

  Future<void> create(String name) {
    final grinder = Grinder(
      id: _ref.read(newIdProvider)(),
      name: name.trim(),
      createdAt: _ref.read(clockProvider)().toUtc(),
    );
    return _data.change((data) => addGrinder(data, grinder));
  }

  Future<void> rename(String id, String name) =>
      _data.change((data) => renameGrinder(data, id, name));

  /// Falha com [GrinderInUse] se o moedor aparece em alguma extração.
  Future<void> delete(String id) =>
      _data.change((data) => deleteGrinder(data, id));
}
