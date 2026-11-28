import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';

/// Por que um nome de moedor foi recusado. O domínio não monta texto; a
/// tela traduz.
enum GrinderNameProblem { empty, duplicate }

/// Apagar um moedor que aparece em extrações não é permitido: elas ficariam
/// sem saber em que moedor foi aquela regulagem (decidido no mock da #6).
class GrinderInUse implements Exception {
  const GrinderInUse(this.shots);

  /// Em quantas extrações o moedor aparece.
  final int shots;

  @override
  String toString() => 'GrinderInUse($shots)';
}

/// Os moedores em ordem alfabética, sem diferenciar maiúsculas.
List<Grinder> grindersByName(BrewData data) =>
    [...data.grinders]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

/// Em quantas extrações o moedor [grinderId] aparece.
int shotsWithGrinder(BrewData data, String grinderId) =>
    data.shots.where((shot) => shot.grinderId == grinderId).length;

/// Confere um nome (já sem espaços nas pontas): vazio ou igual ao de outro
/// moedor (sem diferenciar maiúsculas). [exceptId] é o próprio moedor, ao
/// renomear: manter o nome não conta como repetido.
GrinderNameProblem? checkGrinderName(
  BrewData data,
  String name, {
  String? exceptId,
}) {
  final clean = name.trim();
  if (clean.isEmpty) return GrinderNameProblem.empty;
  final taken = data.grinders.any(
    (g) => g.id != exceptId && g.name.toLowerCase() == clean.toLowerCase(),
  );
  return taken ? GrinderNameProblem.duplicate : null;
}

BrewData addGrinder(BrewData data, Grinder grinder) {
  _requireValidName(data, grinder.name);
  return data.copyWith(grinders: [...data.grinders, grinder]);
}

BrewData renameGrinder(BrewData data, String id, String name) {
  _requireValidName(data, name, exceptId: id);
  return data.copyWith(
    grinders: [
      for (final g in data.grinders)
        if (g.id == id) g.copyWith(name: name.trim()) else g,
    ],
  );
}

/// Apaga o moedor [id]; em uso, falha com [GrinderInUse] e não muda nada.
BrewData deleteGrinder(BrewData data, String id) {
  final shots = shotsWithGrinder(data, id);
  if (shots > 0) throw GrinderInUse(shots);
  return data.copyWith(
    grinders: [
      for (final g in data.grinders)
        if (g.id != id) g,
    ],
  );
}

/// As telas conferem o nome antes ([checkGrinderName]); isto garante a
/// regra mesmo se alguém chamar direto.
void _requireValidName(BrewData data, String name, {String? exceptId}) {
  final problem = checkGrinderName(data, name, exceptId: exceptId);
  if (problem != null) throw ArgumentError.value(name, 'name', problem.name);
}
