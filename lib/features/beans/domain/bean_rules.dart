import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O que o formulário de grão preenche. O resto do [Bean] (id, data de
/// criação, referência, arquivado) não é do formulário.
class BeanDraft {
  const BeanDraft({
    required this.roaster,
    required this.name,
    this.origin,
    this.process,
    this.variety,
    this.roastDate,
    this.openedDate,
    this.bagGrams,
    this.notes,
    this.ground = false,
    this.packNotes = const [],
    this.roastLevel,
  });

  /// O rascunho de um grão existente (para editar).
  BeanDraft.of(Bean bean)
    : roaster = bean.roaster,
      name = bean.name,
      origin = bean.origin,
      process = bean.process,
      variety = bean.variety,
      roastDate = bean.roastDate,
      openedDate = bean.openedDate,
      bagGrams = switch (bean.bagGrams) {
        final grams? => _plain(grams),
        null => null,
      },
      notes = bean.notes,
      ground = bean.ground,
      packNotes = bean.packNotes,
      roastLevel = bean.roastLevel;

  /// O rascunho de um novo pacote do mesmo café (#106): copia o que é do
  /// café (torrefação, nome, origem, processo, torra, variedade, pó, notas do
  /// pacote e peso). As datas e as anotações são do pacote, e vêm vazias.
  BeanDraft.newPackOf(Bean bean)
    : roaster = bean.roaster,
      name = bean.name,
      origin = bean.origin,
      process = bean.process,
      variety = bean.variety,
      roastDate = null,
      openedDate = null,
      bagGrams = switch (bean.bagGrams) {
        final grams? => _plain(grams),
        null => null,
      },
      notes = null,
      ground = bean.ground,
      packNotes = bean.packNotes,
      roastLevel = bean.roastLevel;

  final String roaster;
  final String name;
  final String? origin;
  final CoffeeProcess? process;
  final String? variety;
  final DateTime? roastDate;
  final DateTime? openedDate;

  /// O peso do pacote como foi digitado ("250" ou "340,5"); vazio = sem peso.
  final String? bagGrams;
  final String? notes;

  /// Pacote de pó, já moído (#64).
  final bool ground;

  /// As notas do pacote (#77): ids de sabores.
  final List<String> packNotes;

  /// A torra (#103).
  final RoastLevel? roastLevel;

  /// O peso digitado, ou `null` (vazio ou inválido).
  double? get bagGramsValue => parseDecimal(bagGrams ?? '');

  /// [bean] com os campos do rascunho: textos sem espaços nas pontas, e
  /// vazio vira `null`.
  Bean applyTo(Bean bean) => bean.copyWith(
    roaster: roaster.trim(),
    name: name.trim(),
    origin: _clean(origin),
    process: process,
    variety: _clean(variety),
    roastDate: roastDate,
    openedDate: openedDate,
    bagGrams: switch (bagGramsValue) {
      final grams? => roundGrams(grams),
      null => null,
    },
    notes: _clean(notes),
    ground: ground,
    packNotes: packNotes,
    roastLevel: roastLevel,
  );
}

/// O número sem o ".0" quando é redondo: "250", "340.5".
String _plain(double grams) => grams == grams.roundToDouble()
    ? grams.round().toString()
    : grams.toString();

String? _clean(String? text) {
  final clean = text?.trim();
  return clean == null || clean.isEmpty ? null : clean;
}

/// Por que um campo do formulário foi recusado. A tela traduz.
enum BeanFieldProblem {
  roasterEmpty,
  nameEmpty,
  roastDateInFuture,
  openedDateInFuture,
  bagGramsInvalid,
}

/// Os problemas do rascunho, para mostrar em cada campo. Vazio = pode
/// salvar. [today] é o dia de hoje (do relógio do app).
Set<BeanFieldProblem> checkBean(BeanDraft draft, DateTime today) => {
  if (draft.roaster.trim().isEmpty) BeanFieldProblem.roasterEmpty,
  if (draft.name.trim().isEmpty) BeanFieldProblem.nameEmpty,
  if (draft.roastDate case final date? when _day(date).isAfter(_day(today)))
    BeanFieldProblem.roastDateInFuture,
  if (draft.openedDate case final date? when _day(date).isAfter(_day(today)))
    BeanFieldProblem.openedDateInFuture,
  if (_clean(draft.bagGrams) != null && (draft.bagGramsValue ?? 0) <= 0)
    BeanFieldProblem.bagGramsInvalid,
};

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

/// Dias de calendário entre [date] (a torra ou a abertura) e [today] (de
/// 20/11 a 28/11: 8), sem depender da hora do dia.
int daysSince(DateTime date, DateTime today) =>
    _day(today).difference(_day(date)).inDays;

/// A variedade que o app mostra junto do nome (#111), ou `null`: sem
/// variedade, ou quando ela é o próprio nome ("Catucaí", #23), sem
/// diferenciar maiúsculas nem os espaços nas pontas.
String? shownVariety(Bean bean) {
  final variety = bean.variety?.trim() ?? '';
  if (variety.isEmpty) return null;
  return variety.toLowerCase() == bean.name.trim().toLowerCase()
      ? null
      : variety;
}

/// A origem para a linha de fatos (#127), ou `null` se ela já está no
/// nome: o "Gourmet Sul de Minas" da 3 Corações não repete "Sul de Minas".
/// Ignora maiúsculas e os espaços nas pontas, como [shownVariety].
String? shownOrigin(Bean bean) {
  final origin = bean.origin?.trim() ?? '';
  if (origin.isEmpty) return null;
  return bean.name.toLowerCase().contains(origin.toLowerCase()) ? null : origin;
}

/// Como o app chama o grão (#111): "Varietais Acauã". Os Varietais da
/// Orfeu têm todos o mesmo nome; quem os diferencia é a variedade.
String beanTitle(Bean bean) => switch (shownVariety(bean)) {
  final variety? => '${bean.name} $variety',
  null => bean.name,
};

/// O grão [id], ou `null`.
Bean? beanById(BrewData data, String id) {
  for (final bean in data.beans) {
    if (bean.id == id) return bean;
  }
  return null;
}

/// Quando o grão foi usado por último: a extração mais recente dele; sem
/// extração, a data de cadastro.
DateTime lastUsed(BrewData data, Bean bean) => data.shots
    .where((shot) => shot.beanId == bean.id)
    .map((shot) => shot.createdAt)
    .fold(bean.createdAt, (last, at) => at.isAfter(last) ? at : last);

/// Os grãos abertos, o usado mais recentemente no topo: o pacote aberto
/// fica sempre em cima.
List<Bean> activeBeans(BrewData data) =>
    data.beans.where((bean) => !bean.archived).toList()
      ..sort((a, b) => lastUsed(data, b).compareTo(lastUsed(data, a)));

/// Os grãos arquivados, também do usado mais recentemente para o mais
/// antigo.
List<Bean> archivedBeans(BrewData data) =>
    data.beans.where((bean) => bean.archived).toList()
      ..sort((a, b) => lastUsed(data, b).compareTo(lastUsed(data, a)));

/// Quantas extrações o grão tem.
int shotsOfBean(BrewData data, String beanId) =>
    data.shots.where((shot) => shot.beanId == beanId).length;

/// As torrefações já digitadas, sem repetir (sem diferenciar maiúsculas),
/// em ordem alfabética: as sugestões do campo Torrefação.
List<String> knownRoasters(BrewData data) =>
    _known(data, (bean) => bean.roaster);

/// As origens já digitadas (#146), como as torrefações: as sugestões da
/// linha Origem.
List<String> knownOrigins(BrewData data) => _known(data, (bean) => bean.origin);

/// As variedades já digitadas (#146): as sugestões da linha Variedade.
List<String> knownVarieties(BrewData data) =>
    _known(data, (bean) => bean.variety);

List<String> _known(BrewData data, String? Function(Bean) field) {
  final byKey = <String, String>{};
  for (final bean in data.beans) {
    if (field(bean) case final value?) {
      byKey.putIfAbsent(value.toLowerCase(), () => value);
    }
  }
  return byKey.values.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

/// As sugestões para o que já foi digitado: as que contêm o texto, menos a
/// idêntica (já está escrita).
List<String> roasterSuggestions(BrewData data, String typed) {
  final query = typed.trim().toLowerCase();
  if (query.isEmpty) return const [];
  return knownRoasters(data)
      .where((r) => r.toLowerCase().contains(query))
      .where((r) => r.toLowerCase() != query)
      .toList();
}

/// O pacote anterior do grão (#106), ou `null` (sem ele, ou apagado).
Bean? previousPack(BrewData data, Bean bean) => switch (bean.previousBeanId) {
  final id? => beanById(data, id),
  null => null,
};

/// Quando o pacote foi aberto: a data de abertura ou, sem ela, a de cadastro.
DateTime packOpenedOn(Bean bean) => bean.openedDate ?? bean.createdAt.toLocal();

/// De onde parte o primeiro preparo do grão no [method] quando ele ainda não
/// tem extração nesse método (#106): a referência do pacote anterior nesse
/// método ou, sem ela, a última extração dele no método. `null` sem pacote
/// anterior ou sem extração dele no método.
Shot? previousPackSource(BrewData data, Bean bean, BrewMethod method) {
  final previous = previousPack(data, bean);
  if (previous == null) return null;
  return referenceShot(data, previous, method) ??
      latestShot(data, previous.id, method);
}

/// Cria [bean] e, com [archivePrevious], arquiva o pacote anterior a ele (#106) na
/// mesma mudança.
BrewData addBean(BrewData data, Bean bean, {bool archivePrevious = false}) {
  final added = data.copyWith(beans: [...data.beans, bean]);
  return switch (bean.previousBeanId) {
    final id? when archivePrevious => updateBean(
      added,
      id,
      (previous) => previous.copyWith(archived: true),
    ),
    _ => added,
  };
}

BrewData updateBean(BrewData data, String id, Bean Function(Bean) change) =>
    data.copyWith(
      beans: [
        for (final bean in data.beans)
          if (bean.id == id) change(bean) else bean,
      ],
    );

/// A extração de referência do grão no [method], ou `null` (sem referência,
/// ou uma que não existe mais).
Shot? referenceShot(BrewData data, Bean bean, BrewMethod method) {
  final id = bean.references[method];
  if (id == null) return null;
  for (final shot in data.shots) {
    if (shot.id == id && shot.beanId == bean.id && shot.method == method) {
      return shot;
    }
  }
  return null;
}

/// Os sabores já sentidos no grão (#77): os de todas as extrações dele, em
/// qualquer método, na ordem da roda, sem repetir.
List<Flavor> tastedFlavors(BrewData data, Bean bean) => Flavor.fromIds([
  for (final shot in data.shots)
    if (shot.beanId == bean.id) ...shot.flavors,
]);

/// As referências do grão, uma por método, na ordem dos métodos (espresso,
/// depois coado), só as que existem (#63).
List<Shot> referenceShots(BrewData data, Bean bean) => [
  for (final method in BrewMethod.values) ?referenceShot(data, bean, method),
];

/// A referência que o cartão do grão mostra (#63): a do método da extração
/// mais recente; sem ela, a de outro método; ou nenhuma.
Shot? cardReference(BrewData data, Bean bean) {
  final last = data.shots
      .where((shot) => shot.beanId == bean.id)
      .fold<Shot?>(
        null,
        (latest, shot) =>
            latest == null || shot.createdAt.isAfter(latest.createdAt)
            ? shot
            : latest,
      );
  final all = referenceShots(data, bean);
  return all.where((shot) => shot.method == last?.method).firstOrNull ??
      all.firstOrNull;
}

/// Marca [shotId] como a referência do grão [beanId] no [method] (ou tira
/// a desse método, com `null`). Cada grão tem no máximo uma por método:
/// marcar outra troca, e a do outro método não muda (#62). A extração tem de
/// ser do grão e do método.
BrewData setReference(
  BrewData data,
  String beanId,
  BrewMethod method,
  String? shotId,
) {
  if (shotId != null &&
      !data.shots.any(
        (s) => s.id == shotId && s.beanId == beanId && s.method == method,
      )) {
    throw ArgumentError.value(
      shotId,
      'shotId',
      'não é uma extração do grão nesse método',
    );
  }
  return updateBean(
    data,
    beanId,
    (bean) => bean.copyWith(
      references: {
        for (final MapEntry(:key, :value) in bean.references.entries)
          if (key != method) key: value,
        method: ?shotId,
      },
    ),
  );
}
