import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/helpers.dart';

void main() {
  test('lê o nome do tema; desconhecido ou vazio é o do aparelho', () {
    expect(parseThemeMode('dark'), ThemeMode.dark);
    expect(parseThemeMode('light'), ThemeMode.light);
    expect(parseThemeMode('sepia'), ThemeMode.system);
    expect(parseThemeMode(null), ThemeMode.system);
  });

  test('o shared_preferences guarda a escolha numa chave própria', () async {
    SharedPreferences.setMockInitialValues({});
    const storage = PrefsThemeModeStorage();

    expect(await storage.read(), ThemeMode.system);
    await storage.write(ThemeMode.dark);
    expect(await storage.read(), ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefsThemeModeStorage.key), 'dark');
  });

  test('o padrão é o shared_preferences', () {
    expect(
      createContainer().read(themeModeStorageProvider),
      isA<PrefsThemeModeStorage>(),
    );
  });

  test('começa na escolha lida e grava a nova', () async {
    final storage = MemoryThemeModeStorage(ThemeMode.light);
    final container = createContainer(
      overrides: [
        themeModeStorageProvider.overrideWithValue(storage),
        initialThemeModeProvider.overrideWithValue(ThemeMode.light),
      ],
    );

    expect(container.read(appThemeModeProvider), ThemeMode.light);
    await container.read(appThemeModeProvider.notifier).select(ThemeMode.dark);

    expect(container.read(appThemeModeProvider), ThemeMode.dark);
    expect(await storage.read(), ThemeMode.dark);
  });
}
