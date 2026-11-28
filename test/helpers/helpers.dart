import 'package:brewdex/app.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

export 'package:brewdex/core/l10n/l10n.dart' show english, portuguese;

/// Tamanhos de tela usados nos testes responsivos: celular e tela larga.
const compactSize = Size(400, 800);
const expandedSize = Size(1400, 900);

/// Os textos de cada idioma, para conferir rótulos sem montar uma tela.
final AppLocalizations ptText = lookupAppLocalizations(const Locale('pt'));
final AppLocalizations enText = lookupAppLocalizations(const Locale('en'));

Future<void> setScreenSize(WidgetTester tester, Size size) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Um `ProviderContainer` descartado no fim do teste.
ProviderContainer createContainer({List<Override> overrides = const []}) {
  final container = ProviderContainer(retry: noRetry, overrides: overrides);
  addTearDown(container.dispose);
  return container;
}

/// Monta um widget isolado com tema, tradução (pt-BR por padrão; `locale:
/// english` para os testes em inglês) e Riverpod.
Future<void> pumpWidgetApp(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Size size = compactSize,
  Locale locale = portuguese,
}) async {
  await setScreenSize(tester, size);
  await tester.pumpWidget(
    ProviderScope(
      retry: noRetry,
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        supportedLocales: supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: child,
      ),
    ),
  );
}

/// Monta o app completo (rotas, tema e tradução). O idioma vem do
/// "aparelho" do teste: [locales], em ordem de preferência.
Future<void> pumpFullApp(
  WidgetTester tester, {
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
  List<Override> overrides = const [],
}) async {
  await setScreenSize(tester, size);
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      retry: noRetry,
      overrides: overrides,
      child: const BrewDexApp(),
    ),
  );
  await tester.pumpAndSettle();
}
