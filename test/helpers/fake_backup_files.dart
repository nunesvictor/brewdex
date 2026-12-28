import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:brewdex/core/web/browser_stub.dart';
import 'package:brewdex/features/local/data/backup_files.dart';

/// Um "navegador" de mentira para o backup: guarda o que foi baixado e
/// entrega o arquivo que o teste escolher.
class FakeBackupFiles implements BackupFiles {
  FakeBackupFiles({this.picked, this.failSave = false, this.failPick = false});

  /// O arquivo que a pessoa "escolhe"; `null` = desistiu.
  PickedFile? picked;
  bool failSave;
  bool failPick;

  final saved = <String, String>{};

  /// De onde saiu a folha do último [save].
  Rect? origin;

  @override
  Future<void> save(String name, String content, {Rect? origin}) async {
    if (failSave) throw StateError('sem permissão');
    saved[name] = content;
    this.origin = origin;
  }

  @override
  Future<PickedFile?> pick() async {
    if (failPick) throw StateError('ilegível');
    return picked;
  }
}

/// Um arquivo com [content] como texto.
PickedFile textFile(String name, String content) =>
    (name: name, bytes: Uint8List.fromList(utf8.encode(content)));
