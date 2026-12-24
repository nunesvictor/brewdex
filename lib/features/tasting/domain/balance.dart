import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O equilíbrio da xícara (#144): um ponto entre ácido e amargo. É só outra
/// forma de dizer a acidez e o amargor que já existem (#76); nada muda nos
/// dados, e a dica de ajuste (#78) segue a mesma regra.
enum Balance {
  /// Acidez alta, amargor baixo.
  verySour(acidity: TasteLevel.high, bitterness: TasteLevel.low),

  /// Acidez média, amargor baixo.
  sour(acidity: TasteLevel.medium, bitterness: TasteLevel.low),

  /// Os dois no meio.
  even(acidity: TasteLevel.medium, bitterness: TasteLevel.medium),

  /// Acidez baixa, amargor médio.
  bitter(acidity: TasteLevel.low, bitterness: TasteLevel.medium),

  /// Acidez baixa, amargor alto.
  veryBitter(acidity: TasteLevel.low, bitterness: TasteLevel.high);

  Balance({required this.acidity, required this.bitterness});

  final TasteLevel acidity;
  final TasteLevel bitterness;

  /// O ponto de uma acidez e um amargor gravados: a diferença entre eles.
  /// Um só gravado conta o outro como médio; nenhum, sem ponto.
  static Balance? of(TasteLevel? acidity, TasteLevel? bitterness) {
    if (acidity == null && bitterness == null) return null;
    final a = (acidity ?? TasteLevel.medium).index;
    final b = (bitterness ?? TasteLevel.medium).index;
    return Balance.values[b - a + 2];
  }
}
