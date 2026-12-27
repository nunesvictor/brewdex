import 'dart:async';

import 'package:brewdex/core/web/browser.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O aviso sonoro do guia (#189): duas batidas de colher na borda da
/// caneca, a cada troca de etapa. Nos testes, um substituto que conta.
class Chime {
  const Chime();

  /// O arquivo do som (a origem em `assets/sounds/ORIGEM.md`).
  static const asset = 'assets/sounds/colher.mp3';

  /// Prepara o som. Precisa rodar dentro de um toque (o "Começar"): o
  /// iPhone só libera o áudio assim. A liberação acontece antes do
  /// primeiro `await`, ainda dentro do toque.
  Future<void> prepare() async {
    unlockAudio();
    final data = await rootBundle.load(asset);
    loadSound(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  }

  /// Toca o aviso (sem efeito se o som ainda não estiver pronto).
  void play() => playSound();
}

/// O aviso sonoro do app. Como o relógio, trocado nos testes.
final chimeProvider = Provider<Chime>((ref) => const Chime());
