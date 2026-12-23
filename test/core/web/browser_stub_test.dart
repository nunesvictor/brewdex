import 'dart:typed_data';

import 'package:brewdex/core/web/browser_stub.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fora do navegador, não há página para escolher ou baixar', () {
    expect(() => pickFileInPage(accept: '.json'), throwsUnsupportedError);
    expect(
      () => downloadFile('a.json', Uint8List(0), type: 'application/json'),
      throwsUnsupportedError,
    );
  });

  test('sem página: abrir e trocar o endereço também', () {
    expect(() => openUrl('https://x'), throwsUnsupportedError);
    expect(() => replaceUrl('https://x'), throwsUnsupportedError);
  });

  test('sem tela: manter acesa não faz nada (#143)', () {
    expect(() => keepScreenOn(on: true), returnsNormally);
    expect(() => keepScreenOn(on: false), returnsNormally);
  });
}
