import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/l10n/app_localizations.dart';

/// O nome do tipo de leite.
String milkKindLabel(AppLocalizations l10n, MilkKind kind) => switch (kind) {
  MilkKind.whole => l10n.milkKindWhole,
  MilkKind.semiSkimmed => l10n.milkKindSemiSkimmed,
  MilkKind.skimmed => l10n.milkKindSkimmed,
  MilkKind.lactoseFree => l10n.milkKindLactoseFree,
  MilkKind.plant => l10n.milkKindPlant,
  MilkKind.other => l10n.milkKindOther,
};
