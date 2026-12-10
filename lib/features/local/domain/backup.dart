import 'dart:convert';

import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';

/// O nome do arquivo de backup: `brewdex-2026-11-29.json`, pela data de
/// [now] (no horário do aparelho).
String backupFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'brewdex-${now.year}-${two(now.month)}-${two(now.day)}.json';
}

/// O backup: o mesmo documento salvo no aparelho, com `schemaVersion` e os
/// carimbos do sync (#43), indentado para dar para ler num editor de texto.
String encodeBackup(BrewFile file) =>
    const JsonEncoder.withIndent('  ').convert(encodeBrewFile(file));

/// Lê um arquivo de backup. Usa a mesma leitura dos dados salvos
/// ([decodeBrewFile]): as mesmas regras e migrações. Falha com um
/// `DataFailure`, sem dados pela metade.
BrewFile decodeBackup(List<int> bytes) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const DataFailure(DataProblem.unreadable);
  }
  return decodeBrewFile(json);
}

/// Quanto há num documento, para comparar antes de substituir.
typedef BrewDataCounts = ({int beans, int grinders, int shots, int milks});

BrewDataCounts countData(BrewData data) => (
  beans: data.beans.length,
  grinders: data.grinders.length,
  shots: data.shots.length,
  milks: data.milks.length,
);
