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

/// O que o nome do leite não diz (#123): o tipo e o "sem lactose", em
/// minúsculas ("integral, sem lactose"). `null` sem nenhum dos dois.
String? milkDescription(AppLocalizations l10n, Milk milk) {
  final parts = [
    if (milk.kind case final kind?) milkKindLabel(l10n, kind).toLowerCase(),
    if (milk.lactoseFree) l10n.milkLactoseFreeTag,
  ];
  return parts.isEmpty ? null : parts.join(', ');
}
