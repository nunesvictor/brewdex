import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:brewdex/core/web/browser.dart' show PickedFile;
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// O app do iPhone (#193): o que no PWA é da página do Safari
// (`core/web/browser_web.dart`), aqui pelos plugins do sistema, como no
// `core/platform/` do iShinyDex. Só chamadas aos plugins, sem decisão: quem
// escolhe entre este arquivo e o navegador (por `kIsWeb`) recebe estas
// funções por parâmetro e é testado com falsos. Por isso, como o
// browser_web.dart, este arquivo fica fora da cobertura: só roda no
// aparelho.

/// Oferece o arquivo pela folha de compartilhar do iOS ("Salvar em
/// Arquivos", AirDrop, Mail). [origin] é de onde a folha sai no iPad: lá ela
/// é um balão, e sem a origem o iOS a recusa.
Future<void> shareFile(
  String name,
  Uint8List bytes, {
  required String type,
  Rect? origin,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: type, name: name)],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
    ),
  );
}

/// Escolhe um arquivo .json pelo seletor do iOS (o app Arquivos); `null` se
/// a pessoa desistir.
Future<PickedFile?> pickJsonFile() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.xFile.readAsBytes());
}

/// Mantém a tela acesa (ou devolve ao normal). Um pedido recusado não
/// atrapalha o cronômetro: a tela só segue apagando.
void keepScreenOn({required bool on}) =>
    unawaited(WakelockPlus.toggle(enable: on).catchError((Object _) {}));

/// O tocador do aviso do guia, criado no primeiro preparo.
AudioPlayer? _chime;

/// Prepara o aviso do guia ([asset] como no pubspec, `assets/...`). Na
/// categoria "playback" o som toca mesmo com a chave do silencioso, como no
/// PWA; "mixWithOthers" não para a música que estiver tocando.
Future<void> prepareChime(String asset) async {
  final player = _chime ??= AudioPlayer();
  try {
    await player.setAudioContext(
      AudioContext(
        // A categoria padrão do AudioContextIOS já é a "playback".
        iOS: AudioContextIOS(
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
    // O AssetSource já parte de assets/.
    await player.setSource(AssetSource(asset.replaceFirst('assets/', '')));
  } on Object {
    // Sem som, o guia segue com a vibração.
  }
}

/// Toca o aviso do começo (sem efeito se ainda não foi preparado).
void playChime() {
  final player = _chime;
  if (player == null) return;
  unawaited(
    player.stop().then((_) => player.resume()).catchError((Object _) {}),
  );
}
