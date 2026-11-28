import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O tema escolhido em Ajustes: o do aparelho ([ThemeMode.system], o
/// padrão), claro ou escuro. É deste aparelho: não vai para o documento de
/// dados nem para o backup. Como no iShinyDex.
ThemeMode parseThemeMode(String? value) => ThemeMode.values.firstWhere(
  (mode) => mode.name == value,
  orElse: () => ThemeMode.system,
);

/// Guarda a escolha do tema.
abstract interface class ThemeModeStorage {
  Future<ThemeMode> read();
  Future<void> write(ThemeMode mode);
}

/// No `shared_preferences`, numa chave à parte do documento de dados.
class PrefsThemeModeStorage implements ThemeModeStorage {
  const PrefsThemeModeStorage();

  static const key = 'brewdex.themeMode';

  @override
  Future<ThemeMode> read() async =>
      parseThemeMode((await SharedPreferences.getInstance()).getString(key));

  @override
  Future<void> write(ThemeMode mode) async {
    await (await SharedPreferences.getInstance()).setString(key, mode.name);
  }
}

/// Em memória, para os testes.
class MemoryThemeModeStorage implements ThemeModeStorage {
  MemoryThemeModeStorage([this.mode = ThemeMode.system]);

  ThemeMode mode;

  @override
  Future<ThemeMode> read() async => mode;

  @override
  Future<void> write(ThemeMode mode) async => this.mode = mode;
}

final themeModeStorageProvider = Provider<ThemeModeStorage>(
  (ref) => const PrefsThemeModeStorage(),
);

/// A escolha lida antes do `runApp` (`main.dart`), para o primeiro quadro já
/// sair no tema certo, sem piscar no tema do aparelho.
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

/// O tema escolhido. Trocar vale na hora (o `MaterialApp` reconstrói com o
/// `themeMode` novo) e fica guardado no aparelho.
final appThemeModeProvider = NotifierProvider<AppThemeModeNotifier, ThemeMode>(
  AppThemeModeNotifier.new,
);

class AppThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(initialThemeModeProvider);

  Future<void> select(ThemeMode mode) async {
    state = mode;
    await ref.read(themeModeStorageProvider).write(mode);
  }
}
