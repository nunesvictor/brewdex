import 'dart:convert';
import 'dart:ui';

import 'package:brewdex/core/platform/native.dart' as native;
import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:flutter/foundation.dart';

/// Baixar e escolher o arquivo de backup.
abstract interface class BackupFiles {
  /// Entrega [content] como o arquivo [name]: no PWA, um download; no app do
  /// iPhone, a folha de compartilhar, que sai de [origin] no iPad.
  Future<void> save(String name, String content, {Rect? origin});

  /// O arquivo escolhido (nome e bytes), ou `null` se a pessoa desistir.
  Future<browser.PickedFile?> pick();
}

/// O jeito de cada plataforma: a página no PWA, o sistema no app do iPhone
/// (#193).
BackupFiles platformBackupFiles({bool web = kIsWeb}) =>
    web ? const BrowserBackupFiles() : const NativeBackupFiles();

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
  Future<void> save(String name, String content, {Rect? origin}) async =>
      download(name, _utf8(content), type: 'application/json');

  @override
  Future<browser.PickedFile?> pick() =>
      pickInPage(accept: '.json,application/json');
}

/// Pelo sistema, no app do iPhone (#193): a folha de compartilhar
/// ([native.shareFile]) e o seletor do app Arquivos ([native.pickJsonFile]).
/// Por parâmetro para os testes, como no [BrowserBackupFiles].
class NativeBackupFiles implements BackupFiles {
  const NativeBackupFiles({
    this.share = native.shareFile,
    this.pickFile = native.pickJsonFile,
  });

  final Future<void> Function(
    String name,
    Uint8List bytes, {
    required String type,
    Rect? origin,
  })
  share;
  final Future<browser.PickedFile?> Function() pickFile;

  @override
  Future<void> save(String name, String content, {Rect? origin}) =>
      share(name, _utf8(content), type: 'application/json', origin: origin);

  @override
  Future<browser.PickedFile?> pick() => pickFile();
}

Uint8List _utf8(String content) => Uint8List.fromList(utf8.encode(content));
