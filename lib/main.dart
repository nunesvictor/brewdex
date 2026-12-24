import 'package:brewdex/app.dart';
import 'package:brewdex/core/router/browser_navigation.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/features/shots/data/guide_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  // O shared_preferences usa canais da plataforma, que só existem depois
  // disto; antes do runApp, é preciso pedir.
  WidgetsFlutterBinding.ensureInitialized();
  // Antes do router: vê primeiro as trocas de tela vindas do navegador
  // (#59).
  BrowserNavigation.instance.install();
  // As licenças das fontes do tema, na tela de licenças.
  AppFonts.registerLicenses();
  // O tema escolhido em Ajustes, para o primeiro quadro já sair nele.
  final themeMode = await const PrefsThemeModeStorage().read();
  // Os métodos com as etapas ligadas no cronômetro (#145).
  final guides = await const PrefsGuideStorage().read();
  runApp(
    ProviderScope(
      retry: noRetry,
      overrides: [
        initialThemeModeProvider.overrideWithValue(themeMode),
        initialGuidesProvider.overrideWithValue(guides),
      ],
      child: const BrewDexApp(),
    ),
  );
}
