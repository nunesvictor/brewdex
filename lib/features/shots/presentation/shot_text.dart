import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:intl/intl.dart';

/// Gramas com uma casa decimal, no formato do idioma (18,5 em pt).
String formatGrams(AppLocalizations l10n, double grams) =>
    NumberFormat('0.0', l10n.localeName).format(grams);

/// A proporção como "1:2,0".
String formatRatio(AppLocalizations l10n, double ratio) =>
    '1:${NumberFormat('0.0', l10n.localeName).format(ratio)}';

/// Quando foi a extração: "hoje, 9:05", "ontem, 9:10" ou "25/11, 8:40" (na
/// hora do aparelho).
String shotWhen(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final time = DateFormat.Hm(l10n.localeName).format(local);
  final day = DateTime(local.year, local.month, local.day);
  final days = DateTime(now.year, now.month, now.day).difference(day).inDays;
  return switch (days) {
    0 => l10n.shotToday(time),
    1 => l10n.shotYesterday(time),
    _ => l10n.shotOnDay(DateFormat.Md(l10n.localeName).format(local), time),
  };
}

/// Gramas sem o ",0" quando é redondo (18 g, 18,5 g): para o resumo da
/// receita de referência.
String formatGramsShort(AppLocalizations l10n, double grams) =>
    NumberFormat('0.#', l10n.localeName).format(grams);

/// O tamanho do filtro: "1 xícara", "2 xícaras" (#33).
String basketSizeLabel(AppLocalizations l10n, BasketSize size) =>
    switch (size) {
      BasketSize.oneCup => l10n.basketOneCup,
      BasketSize.twoCups => l10n.basketTwoCups,
    };

/// A parede do filtro, para os botões: "Parede simples".
String basketWallLabel(AppLocalizations l10n, BasketWall wall) =>
    switch (wall) {
      BasketWall.singleWall => l10n.basketSingleWall,
      BasketWall.doubleWall => l10n.basketDoubleWall,
    };

/// A parede do filtro no meio de uma frase: "parede simples".
String basketWallShort(AppLocalizations l10n, BasketWall wall) =>
    switch (wall) {
      BasketWall.singleWall => l10n.basketSingleWallShort,
      BasketWall.doubleWall => l10n.basketDoubleWallShort,
    };

/// Como a extração foi feita, na linha embaixo da receita: moedor e
/// regulagem, e o filtro ("Oster Xpert na 12 · 1 xícara, parede simples").
/// `null` quando nada disso foi registrado.
String? shotSetup(AppLocalizations l10n, BrewData data, Shot shot) {
  final grind = switch ((
    grinderById(data, shot.grinderId),
    shot.grindSetting,
  )) {
    (final g?, final s?) => l10n.shotGrinderAt(g.name, s),
    (final g?, null) => g.name,
    (null, final s?) => l10n.shotGrindOnly(s),
    (null, null) => null,
  };
  final basket = [
    if (shot.basketSize case final size?) basketSizeLabel(l10n, size),
    if (shot.basketWall case final wall?) basketWallShort(l10n, wall),
  ].join(', ');
  final parts = [?grind, if (basket.isNotEmpty) basket];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// O que mudou no preparo de [shot] em relação a [base] (#87), na linha do
/// cartão: "Regulagem 13 · Parede dupla". `null` quando nada mudou. Só
/// entra o que [shot] registrou (um campo deixado vazio não é mudança).
String? shotSetupChanges(
  AppLocalizations l10n,
  BrewData data,
  Shot shot,
  Shot base,
) {
  final parts = [
    if (shot.grinderId != base.grinderId)
      grinderById(data, shot.grinderId)?.name ?? l10n.shotGrinderNone,
    if (shot.grindSetting case final grind? when grind != base.grindSetting)
      l10n.shotGrindOnly(grind),
    if (shot.basketSize case final size? when size != base.basketSize)
      basketSizeLabel(l10n, size),
    if (shot.basketWall case final wall? when wall != base.basketWall)
      basketWallLabel(l10n, wall),
    if (shot.temperatureC case final t? when t != base.temperatureC) '$t °C',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// O nome do método: "Espresso", "Coado" (#63).
String methodLabel(AppLocalizations l10n, BrewMethod method) =>
    switch (method) {
      BrewMethod.espresso => l10n.methodEspresso,
      BrewMethod.pourOver => l10n.methodPourOver,
    };

/// Segundos como m:ss ("3:45"), o tempo do coado.
String formatMinSec(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Lê o tempo do coado: "3:45", ou só os minutos ("4"). Vazio é `null`
/// (opcional); inválido é 0, que a validação recusa.
int? parseMinSec(String text) {
  final clean = text.trim();
  if (clean.isEmpty) return null;
  final match = RegExp(r'^(\d{1,3})(?::([0-5]\d))?$').firstMatch(clean);
  if (match == null) return 0;
  return int.parse(match[1]!) * 60 + int.parse(match[2] ?? '0');
}

/// A receita da extração na lista: "18,0 g → 36,0 g · 28 s" no espresso;
/// "30 g → 480 g · 3:45" no coado (o tempo, se houver).
String shotRecipeText(AppLocalizations l10n, Shot shot) =>
    switch ((shot.method, shot.timeSeconds)) {
      (BrewMethod.espresso, final seconds) => l10n.shotRecipe(
        formatGrams(l10n, shot.doseGrams),
        formatGrams(l10n, shot.yieldGrams),
        seconds ?? 0,
      ),
      (BrewMethod.pourOver, final seconds?) => l10n.pourOverRecipeTime(
        formatGramsShort(l10n, shot.doseGrams),
        formatGramsShort(l10n, shot.yieldGrams),
        formatMinSec(seconds),
      ),
      (BrewMethod.pourOver, null) => l10n.pourOverRecipe(
        formatGramsShort(l10n, shot.doseGrams),
        formatGramsShort(l10n, shot.yieldGrams),
      ),
    };
