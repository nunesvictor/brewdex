import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/l10n/app_localizations.dart';

/// O nome do tipo de leite.
String milkKindLabel(AppLocalizations l10n, MilkKind kind) => switch (kind) {
  MilkKind.whole => l10n.milkKindWhole,
  MilkKind.semiSkimmed => l10n.milkKindSemiSkimmed,
  MilkKind.skimmed => l10n.milkKindSkimmed,
  MilkKind.plant => l10n.milkKindPlant,
  MilkKind.other => l10n.milkKindOther,
};

/// [text] com a primeira letra maiúscula: "sem lactose · 1 extração", sem o
/// tipo, vira "Sem lactose · 1 extração" (#118).
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
