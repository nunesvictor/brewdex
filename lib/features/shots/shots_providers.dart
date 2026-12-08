import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As ações sobre as extrações. As regras moram em `shot_rules.dart`.
final shotActionsProvider = Provider<ShotActions>(ShotActions.new);

class ShotActions {
  ShotActions(this._ref);

  final Ref _ref;

  BrewDataNotifier get _data => _ref.read(brewDataProvider.notifier);

  /// Cria a extração e devolve o id dela (o aviso usa para o Avaliar).
  Future<String> create(String beanId, ShotDraft draft) async {
    final shot = applyDraft(
      Shot(
        id: _ref.read(newIdProvider)(),
        beanId: beanId,
        doseGrams: 0,
        yieldGrams: 0,
        createdAt: _ref.read(clockProvider)().toUtc(),
      ),
      draft,
    );
    await _data.change((data) => addShot(data, shot));
    return shot.id;
  }

  Future<void> update(String id, ShotDraft draft) =>
      _data.change((data) => updateShot(data, id, draft));

  /// Salva a avaliação (#88).
  Future<void> taste(String id, TastingDraft draft) =>
      _data.change((data) => tasteShot(data, id, draft));

  Future<void> delete(String id) =>
      _data.change((data) => deleteShot(data, id));
}
