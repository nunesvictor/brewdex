import 'package:brewdex/app.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  // O shared_preferences usa canais da plataforma, que só existem depois
  // disto; antes do runApp, é preciso pedir.
  WidgetsFlutterBinding.ensureInitialized();
  // O tema escolhido em Ajustes, para o primeiro quadro já sair nele.
  final themeMode = await const PrefsThemeModeStorage().read();
  runApp(
    ProviderScope(
      retry: noRetry,
      overrides: [initialThemeModeProvider.overrideWithValue(themeMode)],
      child: const BrewDexApp(),
    ),
  );
}
