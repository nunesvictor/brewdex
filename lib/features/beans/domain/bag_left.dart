import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';

/// Quanto resta no pacote (#32): o peso do pacote menos as doses de todas
/// as extrações do grão. É uma estimativa ("~"): o café que vai para o
/// lixo na regulagem não entra na conta.
class BagLeft {
  const BagLeft({
    required this.bagGrams,
    required this.leftGrams,
    required this.doseGrams,
  });

  final double bagGrams;

  /// Nunca menos que zero.
  final double leftGrams;

  /// A dose de costume: a da referência do método da extração mais recente
  /// (#62) ou, sem ela, a dessa extração. `null` antes da primeira.
  final double? doseGrams;

  /// Quantas doses inteiras ainda saem do pacote, ou `null` (sem dose).
  int? get doses => switch (doseGrams) {
    final dose? => (leftGrams / dose).floor(),
    null => null,
  };

  /// De 0 (vazio) a 1 (cheio), para a barra.
  double get fraction => (leftGrams / bagGrams).clamp(0, 1);

  /// Não sai mais uma dose: hora de arquivar.
  bool get empty => leftGrams <= 0 || (doses ?? 1) < 1;

  /// Menos de duas doses: o aviso no cartão.
  bool get low => empty || (doses ?? 2) < 2;
}

/// O que resta do pacote de [bean], ou `null` quando o grão não tem peso.
BagLeft? bagLeftOf(BrewData data, Bean bean) {
  final bag = bean.bagGrams;
  if (bag == null) return null;
  final shots = shotsOfBeanNewestFirst(data, bean.id);
  final used = shots.fold<double>(0, (sum, shot) => sum + shot.doseGrams);
  final left = roundGrams(bag - used);
  return BagLeft(
    bagGrams: bag,
    leftGrams: left < 0 ? 0 : left,
    doseGrams: switch (shots.firstOrNull) {
      final last? => (referenceShot(data, bean, last.method) ?? last).doseGrams,
      null => null,
    },
  );
}
