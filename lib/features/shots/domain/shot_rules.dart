import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/grinders/domain/grinder_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O passo dos botões −/+ de dose e rendimento: a precisão da balança
/// (decidido no mock da #8). O tempo anda de 1 em 1 segundo.
const gramsStep = 0.1;

/// A proporção de partida do coado (#63): 1:16, uns 60 g de pó por litro.
const pourOverRatio = 16;

/// O passo dos botões −/+ no coado: 1 g de pó e 10 g de água.
const pourOverDoseStep = 1.0;
const pourOverWaterStep = 10.0;

/// Os dois campos do coado (#70).
enum PourOverField { coffee, water }

/// Uma sugestão do coado: o campo (`field`), o valor (`grams`) e a
/// proporção mantida (`keptRatio`), que é `null` no ponto de partida (1:16).
typedef PourOverSuggestion = ({
  PourOverField field,
  double grams,
  double? keptRatio,
});

/// A sugestão do coado (#63, #70), ou `null` quando não há o que sugerir.
///
/// - Com um campo só, sugere o outro: pela [baseRatio] (a da receita que
///   veio preenchida) ou, sem ela, pelo ponto de partida, 1:16.
/// - Com os dois, só com a [baseRatio]: o campo que não foi mexido por
///   último ([lastEdited]) segue o que foi, para manter a proporção (trocar
///   de garrafa: a água muda, e o pó acompanha).
/// - Sem sugestão quando o valor já bate.
///
/// O pó sai em gramas inteiras. A água sai em gramas inteiras no ponto de
/// partida (30 g → 480 g) e de 10 em 10 ao manter a proporção, o passo dos
/// botões.
PourOverSuggestion? pourOverSuggestion({
  double? coffee,
  double? water,
  double? baseRatio,
  PourOverField? lastEdited,
}) {
  final c = coffee != null && coffee > 0 ? coffee : null;
  final w = water != null && water > 0 ? water : null;
  final target = switch ((c, w, lastEdited)) {
    (_?, null, _) => PourOverField.water,
    (null, _?, _) => PourOverField.coffee,
    (_?, _?, PourOverField.water) when baseRatio != null =>
      PourOverField.coffee,
    (_?, _?, PourOverField.coffee) when baseRatio != null =>
      PourOverField.water,
    _ => null,
  };
  if (target == null) return null;
  final ratio = baseRatio ?? pourOverRatio.toDouble();
  final grams = switch (target) {
    PourOverField.coffee => (w! / ratio).roundToDouble(),
    PourOverField.water when baseRatio != null =>
      (c! * ratio / pourOverWaterStep).roundToDouble() * pourOverWaterStep,
    PourOverField.water => (c! * ratio).roundToDouble(),
  };
  final current = target == PourOverField.coffee ? c : w;
  if (grams <= 0 || grams == current) return null;
  return (field: target, grams: grams, keptRatio: baseRatio);
}

/// A faixa aceita para a temperatura da água, em °C.
const minTemperatureC = 70;
const maxTemperatureC = 100;

/// O que o formulário de extração preenche: só o preparo. A avaliação
/// (nota, degustação e comentário) vem depois, em [TastingDraft] (#88).
class ShotDraft {
  const ShotDraft({
    this.method = BrewMethod.espresso,
    this.doseGrams,
    this.yieldGrams,
    this.timeSeconds,
    this.grinderId,
    this.grindSetting,
    this.temperatureC,
    this.basketSize,
    this.basketWall,
  });

  /// Os campos de uma extração existente (para editar).
  ShotDraft.of(Shot shot)
    : method = shot.method,
      doseGrams = shot.doseGrams,
      yieldGrams = shot.yieldGrams,
      timeSeconds = shot.timeSeconds,
      grinderId = shot.grinderId,
      grindSetting = shot.grindSetting,
      temperatureC = shot.temperatureC,
      basketSize = shot.basketSize,
      basketWall = shot.basketWall;

  /// O ponto de partida de uma nova extração a partir de [shot]: copia os
  /// ajustes (dose, moedor, regulagem, temperatura e filtro) e o alvo
  /// (rendimento).
  /// Não copia o tempo, que é resultado: só se sabe no fim da extração
  /// (#28); a tela mostra o de [shot] como referência. A avaliação é
  /// daquela xícara e nem entra no rascunho (#88).
  ShotDraft.prefilledFrom(Shot shot)
    : method = shot.method,
      doseGrams = shot.doseGrams,
      yieldGrams = shot.yieldGrams,
      timeSeconds = null,
      grinderId = shot.grinderId,
      grindSetting = shot.grindSetting,
      temperatureC = shot.temperatureC,
      basketSize = shot.basketSize,
      basketWall = shot.basketWall;

  /// Espresso ou coado (#62). No coado, [doseGrams] é o pó e [yieldGrams]
  /// é a água.
  final BrewMethod method;
  final double? doseGrams;
  final double? yieldGrams;
  final int? timeSeconds;
  final String? grinderId;
  final String? grindSetting;
  final int? temperatureC;
  final BasketSize? basketSize;
  final BasketWall? basketWall;

  /// A proporção, quando dose e rendimento são válidos.
  double? get ratio => switch ((doseGrams, yieldGrams)) {
    (final dose?, final out?) when dose > 0 && out > 0 => out / dose,
    _ => null,
  };
}

/// A avaliação de uma extração (#88): a nota, a degustação (#75) e o
/// comentário. Tudo opcional, preenchido depois de tomar.
class TastingDraft {
  const TastingDraft({
    this.rating,
    this.notes,
    this.flavors = const [],
    this.acidity,
    this.sweetness,
    this.bitterness,
    this.body,
  });

  /// A avaliação que a extração já tem (para editar).
  TastingDraft.of(Shot shot)
    : rating = shot.rating,
      notes = shot.notes,
      flavors = shot.flavors,
      acidity = shot.acidity,
      sweetness = shot.sweetness,
      bitterness = shot.bitterness,
      body = shot.body;

  final int? rating;
  final String? notes;

  /// Os ids dos sabores e os quatro atributos.
  final List<String> flavors;
  final TasteLevel? acidity;
  final TasteLevel? sweetness;
  final TasteLevel? bitterness;
  final TasteLevel? body;
}

/// A extração já foi avaliada: tem nota, degustação ou comentário. Sem
/// nada disso, o cartão pede a avaliação (#88).
bool isTasted(Shot shot) =>
    shot.rating != null ||
    shot.notes != null ||
    shot.flavors.isNotEmpty ||
    [
      shot.acidity,
      shot.sweetness,
      shot.bitterness,
      shot.body,
    ].any((level) => level != null);

/// Por que um campo foi recusado. A tela traduz.
enum ShotFieldProblem { dose, yield, time, temperature }

/// Os problemas do rascunho. Vazio = pode salvar.
Set<ShotFieldProblem> checkShot(ShotDraft draft) => {
  if ((draft.doseGrams ?? 0) <= 0) ShotFieldProblem.dose,
  if ((draft.yieldGrams ?? 0) <= 0) ShotFieldProblem.yield,
  // O tempo é obrigatório no espresso; no coado, se vier, tem de valer.
  if (switch (draft.timeSeconds) {
    final t? => t <= 0,
    null => draft.method == BrewMethod.espresso,
  })
    ShotFieldProblem.time,
  if (draft.temperatureC case final t?
      when t < minTemperatureC || t > maxTemperatureC)
    ShotFieldProblem.temperature,
};

/// Lê um número digitado com vírgula ou ponto ("18,5" ou "18.5"); vazio ou
/// inválido vira `null`.
double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Arredonda para o décimo de grama, sem os restos do ponto flutuante
/// (18,1 + 0,1 dá 18,200000000000003).
double roundGrams(double grams) => (grams * 10).roundToDouble() / 10;

/// As extrações do grão, da mais recente para a mais antiga.
List<Shot> shotsOfBeanNewestFirst(BrewData data, String beanId) =>
    data.shots.where((shot) => shot.beanId == beanId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

/// A extração mais recente do grão no [method], ou `null`.
Shot? latestShot(BrewData data, String beanId, BrewMethod method) {
  for (final shot in shotsOfBeanNewestFirst(data, beanId)) {
    if (shot.method == method) return shot;
  }
  return null;
}

/// A extração [id], ou `null`.
Shot? shotById(BrewData data, String id) {
  for (final shot in data.shots) {
    if (shot.id == id) return shot;
  }
  return null;
}

/// A extração com que [shot] se compara no cartão (#87): a referência do
/// método no grão ou, sem ela, a anterior do mesmo método. `null` quando
/// [shot] é a própria referência, ou a primeira sem referência.
Shot? setupBase(BrewData data, Shot shot) {
  final referenceId = switch (data.beans.where((b) => b.id == shot.beanId)) {
    final beans when beans.isNotEmpty => beans.first.references[shot.method],
    _ => null,
  };
  if (referenceId == shot.id) return null;
  if (referenceId != null) {
    if (shotById(data, referenceId) case final reference?) return reference;
  }
  final older = shotsOfBeanNewestFirst(data, shot.beanId)
      .where((s) => s.method == shot.method)
      .skipWhile((s) => s.id != shot.id)
      .skip(1);
  return older.isEmpty ? null : older.first;
}

/// O moedor que uma extração nova começa usando, quando não há uma anterior
/// do grão para copiar: o da extração mais recente de qualquer grão; sem
/// nenhuma, o primeiro em ordem alfabética.
String? defaultGrinderId(BrewData data) {
  final existing = {for (final g in data.grinders) g.id};
  final recent = [...data.shots]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  for (final shot in recent) {
    if (existing.contains(shot.grinderId)) return shot.grinderId;
  }
  final byName = grindersByName(data);
  return byName.isEmpty ? null : byName.first.id;
}

/// O moedor [id], ou `null` (apagado, ou nenhum).
Grinder? grinderById(BrewData data, String? id) {
  for (final grinder in data.grinders) {
    if (grinder.id == id) return grinder;
  }
  return null;
}

/// [shot] com o preparo do rascunho (já validado por [checkShot]). A
/// avaliação fica como estava (#88).
Shot applyDraft(Shot shot, ShotDraft draft) {
  final grind = draft.grindSetting?.trim();
  final espresso = draft.method == BrewMethod.espresso;
  return shot.copyWith(
    method: draft.method,
    doseGrams: draft.doseGrams!,
    yieldGrams: draft.yieldGrams!,
    timeSeconds: draft.timeSeconds,
    grinderId: draft.grinderId,
    grindSetting: grind == null || grind.isEmpty ? null : grind,
    temperatureC: draft.temperatureC,
    // O filtro do porta-filtro é só do espresso.
    basketSize: espresso ? draft.basketSize : null,
    basketWall: espresso ? draft.basketWall : null,
  );
}

/// [shot] com a avaliação (#88). O comentário vazio vira `null`.
Shot applyTasting(Shot shot, TastingDraft draft) {
  final notes = draft.notes?.trim();
  return shot.copyWith(
    rating: draft.rating,
    notes: notes == null || notes.isEmpty ? null : notes,
    flavors: draft.flavors,
    acidity: draft.acidity,
    sweetness: draft.sweetness,
    bitterness: draft.bitterness,
    body: draft.body,
  );
}

BrewData addShot(BrewData data, Shot shot) =>
    data.copyWith(shots: [...data.shots, shot]);

BrewData updateShot(BrewData data, String id, ShotDraft draft) => data.copyWith(
  shots: [
    for (final shot in data.shots)
      if (shot.id == id) applyDraft(shot, draft) else shot,
  ],
);

BrewData tasteShot(BrewData data, String id, TastingDraft draft) =>
    data.copyWith(
      shots: [
        for (final shot in data.shots)
          if (shot.id == id) applyTasting(shot, draft) else shot,
      ],
    );

/// Apaga a extração. Se era uma referência do grão, o grão fica sem
/// referência nesse método (a referência nunca aponta para uma extração que
/// não existe).
BrewData deleteShot(BrewData data, String id) => data.copyWith(
  shots: [
    for (final shot in data.shots)
      if (shot.id != id) shot,
  ],
  beans: [
    for (final bean in data.beans)
      if (bean.references.containsValue(id))
        bean.copyWith(
          references: {
            for (final MapEntry(:key, :value) in bean.references.entries)
              if (value != id) key: value,
          },
        )
      else
        bean,
  ],
);
