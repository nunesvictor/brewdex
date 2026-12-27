import 'dart:typed_data';

/// Arquivo escolhido: nome e conteúdo.
typedef PickedFile = ({String name, Uint8List bytes});

/// Fora do navegador não há página: ver `browser_web.dart`.
Future<PickedFile?> pickFileInPage({required String accept}) =>
    throw UnsupportedError('Só no navegador.');

/// Fora do navegador não há página: ver `browser_web.dart`.
void downloadFile(String name, Uint8List bytes, {required String type}) =>
    throw UnsupportedError('Só no navegador.');

/// Fora do navegador não há página: ver `browser_web.dart`.
void openUrl(String url) => throw UnsupportedError('Só no navegador.');

/// Fora do navegador não há página: ver `browser_web.dart`.
void replaceUrl(String url) => throw UnsupportedError('Só no navegador.');

/// Fora do navegador não há histórico: ver `browser_web.dart`.
void historyBack() => throw UnsupportedError('Só no navegador.');

/// Fora do navegador não há tela para manter acesa: não faz nada.
void keepScreenOn({required bool on}) {}

/// Fora do navegador não há áudio: não faz nada.
void unlockAudio() {}

/// Fora do navegador não há áudio: não faz nada.
void loadSound(Uint8List bytes) {}

/// Fora do navegador não há áudio: não faz nada.
void playSound() {}
