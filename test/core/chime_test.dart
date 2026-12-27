import 'package:brewdex/core/chime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'o som do guia vem no app e, fora do navegador, fica mudo (#189)',
    () async {
      // O arquivo está entre os assets: o app funciona sem internet.
      final data = await rootBundle.load(Chime.asset);
      expect(data.lengthInBytes, greaterThan(1000));

      // Na VM dos testes não há áudio: preparar e tocar não fazem nada.
      const chime = Chime();
      await chime.prepare();
      chime.play();
    },
  );
}
