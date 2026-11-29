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

  Future<void> create(String beanId, ShotDraft draft) {
    final shot = applyDraft(
      Shot(
        id: _ref.read(newIdProvider)(),
        beanId: beanId,
        doseGrams: 0,
        yieldGrams: 0,
        timeSeconds: 0,
        createdAt: _ref.read(clockProvider)().toUtc(),
      ),
      draft,
    );
    return _data.change((data) => addShot(data, shot));
  }

  Future<void> update(String id, ShotDraft draft) =>
      _data.change((data) => updateShot(data, id, draft));

  Future<void> delete(String id) =>
      _data.change((data) => deleteShot(data, id));
}
