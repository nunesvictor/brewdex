import 'dart:convert';

import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  test('o nome do arquivo leva a data', () {
    expect(backupFileName(DateTime(2026, 3, 7, 23)), 'brewdex-2026-03-07.json');
  });

  test('vai e volta, com a versão do formato e legível', () {
    final data = shotsData();
    final text = encodeBackup(BrewFile.of(data));

    expect(text, contains('\n  "schemaVersion": $currentSchemaVersion'));
    expect(text, contains('"updatedAt"'));
    expect(decodeBackup(utf8.encode(text)).data, data);
  });

  test('o que não é um backup é ilegível', () {
    for (final bytes in [
      utf8.encode('{quebrado'),
      utf8.encode('[1, 2]'),
      [0xff, 0xfe, 0x00],
    ]) {
      expect(
        () => decodeBackup(bytes),
        throwsA(
          isA<DataFailure>().having(
            (f) => f.problem,
            'problem',
            DataProblem.unreadable,
          ),
        ),
      );
    }
  });

  test('de uma versão mais nova é recusado', () {
    expect(
      () => decodeBackup(utf8.encode('{"schemaVersion": 99}')),
      throwsA(
        isA<DataFailure>().having(
          (f) => f.problem,
          'problem',
          DataProblem.newerVersion,
        ),
      ),
    );
  });

  test('conta grãos, moedores e extrações', () {
    expect(countData(shotsData()), (beans: 2, grinders: 2, shots: 3, milks: 0));
  });

  test('um backup da v0.1 (formato 1) é importado na v0.3', () {
    final data = decodeBackup(
      utf8.encode(
        '{"schemaVersion": 1, "grinders": [], "shots": [], "beans": ['
        ' {"id": "b1", "roaster": "Orfeu", "name": "Japy",'
        ' "createdAt": "2026-11-28T09:00:00.000Z"}]}',
      ),
    ).data;

    expect(data.beans.single.name, 'Japy');
    expect(data.beans.single.openedDate, isNull);
  });
}
