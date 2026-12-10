import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/ids.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As ações sobre os grãos. As regras moram em `bean_rules.dart`.
final beanActionsProvider = Provider<BeanActions>(BeanActions.new);

class BeanActions {
  BeanActions(this._ref);

  final Ref _ref;

  BrewDataNotifier get _data => _ref.read(brewDataProvider.notifier);

  /// Cria o grão e devolve o id dele. Com [previous], é um novo pacote desse
  /// grão (#106), que com [archivePrevious] é arquivado.
  Future<String> create(
    BeanDraft draft, {
    String? previous,
    bool archivePrevious = false,
  }) async {
    final id = _ref.read(newIdProvider)();
    final bean = draft.applyTo(
      Bean(
        id: id,
        roaster: '',
        name: '',
        createdAt: _ref.read(clockProvider)().toUtc(),
        previousBeanId: previous,
      ),
    );
    await _data.change(
      (data) => addBean(data, bean, archivePrevious: archivePrevious),
    );
    return id;
  }

  Future<void> update(String id, BeanDraft draft) =>
      _data.change((data) => updateBean(data, id, draft.applyTo));

  /// Marca [shotId] como a referência do grão no [method] (ou tira a desse
  /// método, com `null`).
  Future<void> markReference(
    String beanId,
    BrewMethod method,
    String? shotId,
  ) => _data.change((data) => setReference(data, beanId, method, shotId));

  /// Arquivar não apaga nada: o grão sai da lista, as extrações ficam.
  Future<void> setArchived(String id, {required bool archived}) => _data.change(
    (data) => updateBean(data, id, (bean) => bean.copyWith(archived: archived)),
  );
}
