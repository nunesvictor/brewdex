import 'package:brewdex/core/chime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('o som do guia vem no app (#189)', () async {
    // O arquivo está entre os assets: o app funciona sem internet.
    final data = await rootBundle.load(Chime.asset);
    expect(data.lengthInBytes, greaterThan(1000));
  });

  test('no PWA, pela página: na VM dos testes, fica mudo', () async {
    var native = 0;
    final chime = Chime(
      web: true,
      nativePrepare: (_) async => native++,
      nativePlay: () => native++,
    );
    await chime.prepare();
    chime.play();
    expect(native, 0);
  });

  test('no app do iPhone, pelo sistema (#193)', () async {
    final prepared = <String>[];
    var played = 0;
    final chime = Chime(
      web: false,
      nativePrepare: (asset) async => prepared.add(asset),
      nativePlay: () => played++,
    );
    await chime.prepare();
    chime.play();
    expect(prepared, [Chime.asset]);
    expect(played, 1);
  });
}
