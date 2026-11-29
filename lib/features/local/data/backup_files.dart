import 'dart:convert';
import 'dart:typed_data';

import 'package:brewdex/core/web/browser.dart' as browser;

/// Baixar e escolher o arquivo de backup.
abstract interface class BackupFiles {
  /// Baixa [content] como o arquivo [name].
  Future<void> save(String name, String content);

  /// O arquivo escolhido (nome e bytes), ou `null` se a pessoa desistir.
  Future<browser.PickedFile?> pick();
}

/// Pela página do navegador ([browser.downloadFile] e
/// [browser.pickFileInPage]). As duas funções vêm por parâmetro para os
/// testes, que rodam fora do navegador.
class BrowserBackupFiles implements BackupFiles {
  const BrowserBackupFiles({
    this.download = browser.downloadFile,
    this.pickInPage = browser.pickFileInPage,
  });

  final void Function(String name, Uint8List bytes, {required String type})
  download;
  final Future<browser.PickedFile?> Function({required String accept})
  pickInPage;

  @override
  Future<void> save(String name, String content) async => download(
    name,
    Uint8List.fromList(utf8.encode(content)),
    type: 'application/json',
  );

  @override
  Future<browser.PickedFile?> pick() =>
      pickInPage(accept: '.json,application/json');
}
