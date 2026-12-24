import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Os métodos com as etapas ligadas no cronômetro (#145), escolha do "Como
/// fazer". É deste aparelho, como o tema: não vai para os dados, nem para o
/// backup, nem para o sync.
abstract interface class GuideStorage {
  Future<Set<BrewMethod>> read();
  Future<void> write(Set<BrewMethod> methods);
}

/// No `shared_preferences`, numa chave à parte do documento de dados.
class PrefsGuideStorage implements GuideStorage {
  const PrefsGuideStorage();

  static const key = 'brewdex.guides';

  @override
  Future<Set<BrewMethod>> read() async =>
      parseGuides((await SharedPreferences.getInstance()).getStringList(key));

  @override
  Future<void> write(Set<BrewMethod> methods) async {
    await (await SharedPreferences.getInstance()).setStringList(key, [
      for (final method in methods) method.name,
    ]);
  }
}

/// Os nomes guardados; um método que esta versão não conhece fica de fora.
Set<BrewMethod> parseGuides(List<String>? names) => {
  for (final name in names ?? const <String>[])
    ?BrewMethod.values.asNameMap()[name],
};

/// Em memória, para os testes.
class MemoryGuideStorage implements GuideStorage {
  MemoryGuideStorage([Set<BrewMethod>? methods]) : methods = {...?methods};

  Set<BrewMethod> methods;

  @override
  Future<Set<BrewMethod>> read() async => methods;

  @override
  Future<void> write(Set<BrewMethod> methods) async => this.methods = methods;
}

final guideStorageProvider = Provider<GuideStorage>(
  (ref) => const PrefsGuideStorage(),
);

/// A escolha lida antes do `runApp` (`main.dart`), como a do tema.
final initialGuidesProvider = Provider<Set<BrewMethod>>((ref) => const {});

/// Os métodos com as etapas ligadas. Ligar ou desligar vale na hora e fica
/// guardado no aparelho.
final guidesProvider = NotifierProvider<GuidesNotifier, Set<BrewMethod>>(
  GuidesNotifier.new,
);

class GuidesNotifier extends Notifier<Set<BrewMethod>> {
  @override
  Set<BrewMethod> build() => ref.read(initialGuidesProvider);

  Future<void> set(BrewMethod method, {required bool on}) async {
    state = {
      for (final m in state)
        if (m != method) m,
      if (on) method,
    };
    await ref.read(guideStorageProvider).write(state);
  }
}
