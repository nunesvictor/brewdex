import 'package:brewdex/core/l10n/l10n.dart';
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
