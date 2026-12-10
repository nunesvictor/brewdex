import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/beans/domain/bean.dart';

/// O nome do processo no idioma da tela. O `switch` sem `default` faz o
/// compilador cobrar um nome para cada processo novo.
extension CoffeeProcessLabel on CoffeeProcess {
  String label(AppLocalizations l10n) => switch (this) {
    CoffeeProcess.natural => l10n.processNatural,
    CoffeeProcess.washed => l10n.processWashed,
    CoffeeProcess.honey => l10n.processHoney,
    CoffeeProcess.anaerobic => l10n.processAnaerobic,
    CoffeeProcess.other => l10n.processOther,
  };
}

/// O nome da torra no idioma da tela (#103): "Média-clara".
extension RoastLevelLabel on RoastLevel {
  String label(AppLocalizations l10n) => switch (this) {
    RoastLevel.light => l10n.roastLight,
    RoastLevel.mediumLight => l10n.roastMediumLight,
    RoastLevel.medium => l10n.roastMedium,
    RoastLevel.mediumDark => l10n.roastMediumDark,
    RoastLevel.dark => l10n.roastDark,
  };
}
