import 'dart:async';

import 'package:brewdex/core/platform/native.dart' as native;
import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O aviso sonoro do guia (#189): duas batidas de colher na borda da
/// caneca, a cada troca de etapa. No PWA, pelo Web Audio da página; no app
/// do iPhone (#193), pelo `audioplayers`. Nos testes, um substituto que
/// conta.
class Chime {
  const Chime({
    this.web = kIsWeb,
    this.nativePrepare = native.prepareChime,
    this.nativePlay = native.playChime,
  });

  /// O arquivo do som (a origem em `assets/sounds/ORIGEM.md`).
  static const asset = 'assets/sounds/colher.mp3';

  /// No PWA ou no app do iPhone.
  final bool web;
  final Future<void> Function(String asset) nativePrepare;
  final void Function() nativePlay;

  /// Prepara o som. Precisa rodar dentro de um toque (o "Começar"): o
  /// iPhone só libera o áudio da página assim. A liberação acontece antes
  /// do primeiro `await`, ainda dentro do toque.
  Future<void> prepare() async {
    if (!web) {
      await nativePrepare(asset);
      return;
    }
    browser.unlockAudio();
    final data = await rootBundle.load(asset);
    browser.loadSound(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  /// Toca o aviso (sem efeito se o som ainda não estiver pronto).
  void play() => web ? browser.playSound() : nativePlay();
}

/// O aviso sonoro do app. Como o relógio, trocado nos testes.
final chimeProvider = Provider<Chime>((ref) => const Chime());
