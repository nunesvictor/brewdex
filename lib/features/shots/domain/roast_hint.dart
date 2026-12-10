import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';

/// A dica de partida do primeiro espresso de um grão pela torra (#104).
///
/// - `level`: a torra do grão, que dá a linha geral (temperatura e
///   proporção).
/// - `base`: o grão de torra mais próxima com uma receita de espresso no
///   mesmo moedor, para comparar; `null` sem ele (ou com pó de pacote).
/// - `steps`: quantos níveis o grão é mais escuro que `base` (negativo:
///   mais claro). A tela traduz em "um pouco mais grosso", "mais fino"...,
///   nunca em números: cada moedor numera do seu jeito.
typedef RoastHint = ({RoastLevel level, Bean? base, int steps});

/// A receita de espresso de [bean]: a referência ou, sem ela, a última.
Shot? _espressoRecipe(BrewData data, Bean bean) =>
    switch (bean.references[BrewMethod.espresso]) {
      final id? => shotById(data, id),
      null => null,
    } ??
    latestShot(data, bean.id, BrewMethod.espresso);

/// A dica para o primeiro espresso de [bean] no moedor [grinderId], ou
/// `null` quando o grão não tem a torra. Quem chama decide quando ela vale
/// (só sem extração de onde partir).
RoastHint? roastHint(BrewData data, Bean bean, {String? grinderId}) {
  final level = bean.roastLevel;
  if (level == null) return null;
  Bean? base;
  Shot? baseRecipe;
  if (!bean.ground && grinderId != null) {
    for (final other in data.beans) {
      final otherLevel = other.roastLevel;
      if (other.id == bean.id || otherLevel == null) continue;
      final recipe = _espressoRecipe(data, other);
      if (recipe == null || recipe.grinderId != grinderId) continue;
      final distance = (otherLevel.index - level.index).abs();
      final best = base?.roastLevel;
      // A torra mais próxima; no empate, a receita mais recente.
      if (best == null ||
          distance < (best.index - level.index).abs() ||
          (distance == (best.index - level.index).abs() &&
              recipe.createdAt.isAfter(baseRecipe!.createdAt))) {
        base = other;
        baseRecipe = recipe;
      }
    }
  }
  return (
    level: level,
    base: base,
    steps: base == null ? 0 : level.index - base.roastLevel!.index,
  );
}
