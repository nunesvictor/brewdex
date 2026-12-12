import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/domain/milk_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As ações sobre os leites (#97). Cada uma muda o documento e grava; as
/// regras moram em `milk_rules.dart`.
final milkActionsProvider = Provider<MilkActions>(MilkActions.new);

class MilkActions {
  MilkActions(this._ref);

  final Ref _ref;

  BrewDataNotifier get _data => _ref.read(brewDataProvider.notifier);

  /// Devolve o id do leite novo: o preparo (#94) já o escolhe.
  Future<String> create(MilkDraft draft) async {
    final milk = Milk(
      id: _ref.read(newIdProvider)(),
      name: draft.name.trim(),
      kind: draft.kind,
      lactoseFree: lactoseFreeOf(draft),
      createdAt: _ref.read(clockProvider)().toUtc(),
    );
    await _data.change((data) => addMilk(data, milk));
    return milk.id;
  }

  Future<void> edit(String id, MilkDraft draft) =>
      _data.change((data) => editMilk(data, id, draft));

  Future<void> delete(String id) =>
      _data.change((data) => deleteMilk(data, id));
}
