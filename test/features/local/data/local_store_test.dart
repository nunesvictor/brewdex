import 'package:brewdex/features/local/data/local_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// Um navegador que recusa gravar (cota cheia, modo privado).
class RefusingPrefs extends SharedPreferencesStorePlatform {
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;

  @override
  Future<Map<String, Object>> getAll() async => {};

  @override
  Future<bool> remove(String key) async => true;

  @override
  Future<bool> clear() async => true;
}

void main() {
  group('PrefsLocalStore', () {
    test('nada salvo num aparelho novo', () async {
      SharedPreferences.setMockInitialValues({});

      expect(await const PrefsLocalStore().read(), isNull);
    });

    test('grava e lê o documento na chave do BrewDex', () async {
      SharedPreferences.setMockInitialValues({});
      const store = PrefsLocalStore();

      await store.write('{"schemaVersion":1}');

      expect(await store.read(), '{"schemaVersion":1}');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(PrefsLocalStore.dataKey), '{"schemaVersion":1}');
    });
  });

  test('avisa quando o navegador recusa gravar', () async {
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = RefusingPrefs();
    addTearDown(SharedPreferences.resetStatic);

    await expectLater(
      const PrefsLocalStore().write('{}'),
      throwsA(isA<StateError>()),
    );
  });

  test('MemoryLocalStore guarda e conta as gravações', () async {
    final store = MemoryLocalStore('a');

    expect(await store.read(), 'a');
    await store.write('b');
    expect(await store.read(), 'b');
    expect(store.writes, 1);
  });
}
