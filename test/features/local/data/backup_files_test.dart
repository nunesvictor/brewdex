import 'dart:convert';
import 'dart:typed_data';

import 'package:brewdex/features/local/data/backup_files.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_backup_files.dart';
import '../../../helpers/helpers.dart';

void main() {
  test('o padrão é pela página do navegador', () {
    expect(
      createContainer().read(backupFilesProvider),
      isA<BrowserBackupFiles>(),
    );
  });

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
}
