import 'dart:convert';

import 'package:brewdex/app.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

/// Um armazenamento em memória já com [data] salvo.
MemoryLocalStore storeWith(BrewData data) =>
    MemoryLocalStore(jsonEncode(encodeBrewData(data)));

/// Um armazenamento que recusa gravar (a gravação falha).
class FailingLocalStore extends MemoryLocalStore {
  FailingLocalStore([super.raw]);

  @override
  Future<void> write(String raw) => Future.error(StateError('disco cheio'));
}

/// O documento como está gravado em [store].
BrewData savedData(MemoryLocalStore store) =>
    decodeBrewData(jsonDecode(store.raw!));

/// Monta um widget isolado com tema, tradução (pt-BR por padrão; `locale:
/// english` para os testes em inglês) e Riverpod.
Future<void> pumpWidgetApp(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Size size = compactSize,
  Locale locale = portuguese,
  LocalStore? store,
}) async {
  await setScreenSize(tester, size);
  await tester.pumpWidget(
    ProviderScope(
      retry: noRetry,
      overrides: [
        localStoreProvider.overrideWithValue(store ?? MemoryLocalStore()),
        ...overrides,
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: child,
      ),
    ),
  );
}

/// Monta o app completo (rotas, tema e tradução), sobre um armazenamento em
/// memória ([store]; vazio por padrão). O idioma vem do "aparelho" do
/// teste: [locales], em ordem de preferência. Com [location], já abre
/// nessa rota.
Future<void> pumpFullApp(
  WidgetTester tester, {
  Size size = compactSize,
  List<Locale> locales = const [portuguese],
  LocalStore? store,
  ThemeModeStorage? themeStorage,
  ThemeMode initialTheme = ThemeMode.system,
  GuideStorage? guideStorage,
  String? location,
  List<Override> overrides = const [],
}) async {
  await setScreenSize(tester, size);
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      retry: noRetry,
      overrides: [
        localStoreProvider.overrideWithValue(store ?? MemoryLocalStore()),
        themeModeStorageProvider.overrideWithValue(
          themeStorage ?? MemoryThemeModeStorage(),
        ),
        initialThemeModeProvider.overrideWithValue(initialTheme),
        guideStorageProvider.overrideWithValue(
          guideStorage ?? MemoryGuideStorage(),
        ),
        ...overrides,
      ],
      child: const BrewDexApp(),
    ),
  );
  if (location != null) appRouter(tester).go(location);
  await tester.pumpAndSettle();
}

/// O router do app montado por [pumpFullApp].
GoRouter appRouter(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BrewDexApp)))
        .read(routerProvider);
