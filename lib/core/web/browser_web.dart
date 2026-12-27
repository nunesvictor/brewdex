import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Arquivo escolhido: nome e conteúdo.
typedef PickedFile = ({String name, Uint8List bytes});

/// Abre o seletor de arquivos do sistema; `null` se a pessoa desistir.
///
/// O `<input type=file>` fica na página até a escolha chegar: o Safari do
/// iOS não avisa a escolha (evento `change`) a um input fora da página, que
/// é o que o `file_picker` faz (lição do iShinyDex, frontend#120). Este
/// arquivo só roda no navegador e fica fora da cobertura dos testes (VM).
Future<PickedFile?> pickFileInPage({required String accept}) {
  final completer = Completer<PickedFile?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept;
  // Invisível, mas na página (sem display:none, que alguns navegadores
  // tratam como fora dela).
  input.style.cssText =
      'position:fixed;top:0;left:0;width:1px;height:1px;opacity:0;'
      'pointer-events:none';

  void finish(PickedFile? file, [Object? error]) {
    input.remove();
    if (completer.isCompleted) return;
    error == null ? completer.complete(file) : completer.completeError(error);
  }

  Future<void> read(web.File file) async {
    try {
      final buffer = await file.arrayBuffer().toDart;
      finish((name: file.name, bytes: buffer.toDart.asUint8List()));
    } on Object catch (error) {
      finish(null, error);
    }
  }

  input
    ..addEventListener(
      'change',
      (web.Event _) {
        final file = input.files?.item(0);
        file == null ? finish(null) : unawaited(read(file));
      }.toJS,
    )
    ..addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
  web.document.body!.append(input);
  input.click();
  return completer.future;
}

/// Baixa [bytes] como o arquivo [name]: um link temporário para um Blob.
void downloadFile(String name, Uint8List bytes, {required String type}) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..style.display = 'none';
  web.document.body!.append(link);
  link
    ..click()
    ..remove();
  // O navegador já começou o download; o endereço pode ser liberado depois.
  Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
}

/// Sai do app para [url] na mesma aba (o login do Dropbox, #44, que volta
/// para o app).
void openUrl(String url) => web.window.location.assign(url);

/// Troca o endereço da barra sem recarregar (tira o `?code=` da volta do
/// login do Dropbox).
void replaceUrl(String url) => web.window.history.replaceState(null, '', url);

/// Volta uma entrada no histórico da página, como o voltar do navegador
/// (#51): sair de um formulário sem deixar o formulário no histórico.
void historyBack() => web.window.history.back();

web.WakeLockSentinel? _wakeLock;
JSFunction? _wakeAgain;

/// Mantém a tela acesa enquanto [on] (o cronômetro, #143), pela Screen Wake
/// Lock API. O navegador solta a trava quando o app vai para o fundo; na
/// volta, ela é pedida de novo. Onde a API não existe, nada acontece.
void keepScreenOn({required bool on}) {
  void request() {
    try {
      unawaited(
        web.window.navigator.wakeLock
            .request('screen')
            .toDart
            .then((sentinel) => _wakeLock = sentinel, onError: (_) => null),
      );
    } on Object {
      // Sem a API: a tela segue o aparelho.
    }
  }

  if (on) {
    if (_wakeAgain != null) return;
    _wakeAgain = ((web.Event _) {
      if (web.document.visibilityState == 'visible') request();
    }).toJS;
    web.document.addEventListener('visibilitychange', _wakeAgain);
    request();
  } else {
    if (_wakeAgain case final listener?) {
      web.document.removeEventListener('visibilitychange', listener);
    }
    _wakeAgain = null;
    try {
      unawaited(_wakeLock?.release().toDart);
    } on Object {
      // Já solta.
    }
    _wakeLock = null;
  }
}

web.AudioContext? _audio;
web.AudioBuffer? _sound;

/// Libera o áudio (#189). O Safari do iPhone só deixa tocar som depois de
/// um toque, então isto roda dentro do toque em "Começar". Pede também para
/// tocar como mídia (`audioSession.type = "playback"`, Safari 16.4+), o que
/// deve valer mesmo com o aparelho no silencioso. Onde não há áudio, nada
/// acontece.
void unlockAudio() {
  try {
    final session = web.window.navigator.getProperty<JSObject?>(
      'audioSession'.toJS,
    );
    session?.setProperty('type'.toJS, 'playback'.toJS);
  } on Object {
    // Sem a API: vale o silencioso do aparelho.
  }
  try {
    final audio = _audio ??= web.AudioContext();
    unawaited(audio.resume().toDart.then((_) {}, onError: (_) {}));
  } on Object {
    // Sem Web Audio: o guia segue sem som.
  }
}

/// Decodifica o som do aviso ([bytes], um mp3) uma vez só.
void loadSound(Uint8List bytes) {
  final audio = _audio;
  if (audio == null || _sound != null) return;
  try {
    // Uma cópia: o navegador toma o buffer para si ao decodificar.
    final copy = Uint8List.fromList(bytes).buffer.toJS;
    unawaited(
      audio
          .decodeAudioData(copy)
          .toDart
          .then((buffer) => _sound = buffer, onError: (_) => null),
    );
  } on Object {
    // Formato não aceito: o guia segue sem som.
  }
}

/// Toca o som do aviso, se já estiver pronto.
void playSound() {
  final audio = _audio;
  final buffer = _sound;
  if (audio == null || buffer == null) return;
  try {
    // O iPhone suspende o áudio quando o app vai para o fundo.
    unawaited(audio.resume().toDart.then((_) {}, onError: (_) {}));
    audio.createBufferSource()
      ..buffer = buffer
      ..connect(audio.destination)
      ..start();
  } on Object {
    // Sem som desta vez.
  }
}
