import 'package:brewdex/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;

export 'package:brewdex/l10n/app_localizations.dart';

/// Os idiomas do app: inglês (o modelo dos textos) e português do Brasil.
const english = Locale('en');
const portuguese = Locale('pt', 'BR');
const supportedLocales = <Locale>[english, portuguese];

/// Os delegates de tradução: os textos do app e os do Material, Cupertino e
/// widgets do `material_ui`. O `localizationsDelegates` gerado pelo gen-l10n
/// traz os do `flutter_localizations`, que o `material_ui` não lê: sem estes,
/// os textos prontos do Material (botões dos diálogos, datas) ficariam sem
/// pt-BR.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// O idioma do app a partir dos idiomas do aparelho, em ordem de
/// preferência: o primeiro português vira pt-BR; sem português, inglês.
Locale resolveLocale(List<Locale>? device) {
  for (final locale in device ?? const <Locale>[]) {
    if (locale.languageCode == portuguese.languageCode) return portuguese;
    if (locale.languageCode == english.languageCode) return english;
  }
  return english;
}

/// Atalho de tradução: `context.l10n.appTitle`.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
