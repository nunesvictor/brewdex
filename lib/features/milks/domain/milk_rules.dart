import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';

/// Por que um nome de leite foi recusado. O domínio não monta texto; a tela
/// traduz.
enum MilkNameProblem { empty, duplicate }

/// O que o diálogo do leite devolve: o nome (já sem espaços nas pontas), o
/// tipo e se é sem lactose (#118).
typedef MilkDraft = ({String name, MilkKind? kind, bool lactoseFree});

/// "Sem lactose" só vale fora do vegetal, que não tem lactose (#118).
bool lactoseFreeOf(MilkDraft draft) =>
    draft.lactoseFree && draft.kind != MilkKind.plant;

/// Os leites em ordem alfabética, sem diferenciar maiúsculas.
List<Milk> milksByName(BrewData data) =>
    [...data.milks]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

/// O leite [id], ou `null` se não existe (nunca existiu ou foi apagado).
Milk? milkById(BrewData data, String? id) {
  for (final milk in data.milks) {
    if (milk.id == id) return milk;
  }
  return null;
}

/// Em quantas extrações o leite [milkId] aparece.
int shotsWithMilk(BrewData data, String milkId) =>
    data.shots.where((shot) => shot.milkId == milkId).length;

/// Confere um nome: vazio ou igual ao de outro leite (sem diferenciar
/// maiúsculas). [exceptId] é o próprio leite, ao editar.
MilkNameProblem? checkMilkName(BrewData data, String name, {String? exceptId}) {
  final clean = name.trim();
  if (clean.isEmpty) return MilkNameProblem.empty;
  final taken = data.milks.any(
    (m) => m.id != exceptId && m.name.toLowerCase() == clean.toLowerCase(),
  );
  return taken ? MilkNameProblem.duplicate : null;
}

BrewData addMilk(BrewData data, Milk milk) {
  _requireValidName(data, milk.name);
  return data.copyWith(milks: [...data.milks, milk]);
}

BrewData editMilk(BrewData data, String id, MilkDraft draft) {
  _requireValidName(data, draft.name, exceptId: id);
  return data.copyWith(
    milks: [
      for (final m in data.milks)
        if (m.id == id)
          m.copyWith(
            name: draft.name.trim(),
            kind: draft.kind,
            lactoseFree: lactoseFreeOf(draft),
          )
        else
          m,
    ],
  );
}

/// Apaga o leite [id]. Ao contrário do moedor, pode estar em uso (#97): as
/// extrações continuam com o id e ficam "sem leite cadastrado". Não
/// reescrevê-las evita que apagar num aparelho mexa nas extrações do outro.
BrewData deleteMilk(BrewData data, String id) => data.copyWith(
  milks: [
    for (final m in data.milks)
      if (m.id != id) m,
  ],
);

void _requireValidName(BrewData data, String name, {String? exceptId}) {
  final problem = checkMilkName(data, name, exceptId: exceptId);
  if (problem != null) throw ArgumentError.value(name, 'name', problem.name);
}
