import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:brewdex/features/local/data/backup_files.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_backup_files.dart';
import '../../../helpers/helpers.dart';

void main() {
  test('a página no PWA, o sistema no app do iPhone (#193)', () {
    // A VM dos testes não é o navegador.
    expect(
      createContainer().read(backupFilesProvider),
      isA<NativeBackupFiles>(),
    );
    expect(platformBackupFiles(web: true), isA<BrowserBackupFiles>());
    expect(platformBackupFiles(web: false), isA<NativeBackupFiles>());
  });

  group('no PWA', () {
    test('baixa como JSON em UTF-8', () async {
      late (String, Uint8List, String) downloaded;
      final files = BrowserBackupFiles(
        download: (name, bytes, {required type}) =>
            downloaded = (name, bytes, type),
      );

      await files.save('b.json', '{"café": 1}');

      expect(downloaded.$1, 'b.json');
      expect(utf8.decode(downloaded.$2), '{"café": 1}');
      expect(downloaded.$3, 'application/json');
    });

    test('escolhe só .json', () async {
      late String accepted;
      final files = BrowserBackupFiles(
        pickInPage: ({required accept}) async {
          accepted = accept;
          return textFile('b.json', '{}');
        },
      );

      expect((await files.pick())?.name, 'b.json');
      expect(accepted, '.json,application/json');
    });
  });

  group('no app do iPhone', () {
    test('compartilha como JSON em UTF-8, saindo de onde foi tocado', () async {
      late (String, Uint8List, String, Rect?) shared;
      final files = NativeBackupFiles(
        share: (name, bytes, {required type, origin}) async =>
            shared = (name, bytes, type, origin),
      );
      const origin = Rect.fromLTWH(10, 20, 300, 80);

      await files.save('b.json', '{"café": 1}', origin: origin);

      expect(shared.$1, 'b.json');
      expect(utf8.decode(shared.$2), '{"café": 1}');
      expect(shared.$3, 'application/json');
      expect(shared.$4, origin);
    });

    test('escolhe pelo seletor do sistema', () async {
      final files = NativeBackupFiles(
        pickFile: () async => textFile('b.json', '{}'),
      );

      expect((await files.pick())?.name, 'b.json');
    });
  });
}
