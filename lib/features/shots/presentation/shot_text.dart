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
    if (shot.basketWall case final wall?)
      switch (wall) {
        BasketWall.singleWall => l10n.basketSingleWallShort,
        BasketWall.doubleWall => l10n.basketDoubleWallShort,
      },
  ].join(', ');
  final parts = [?grind, if (basket.isNotEmpty) basket];
  return parts.isEmpty ? null : parts.join(' · ');
}
