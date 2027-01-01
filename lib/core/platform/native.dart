import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/live_activity.dart';
import 'package:brewdex/core/web/browser.dart' show PickedFile;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/timezone.dart' as tz;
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
    // O padrão (release) descarta o som no stop(), e o playChime para antes
    // de tocar: a colher nunca tocava (#208). No stop, volta ao começo e
    // guarda o som.
    await player.setReleaseMode(ReleaseMode.stop);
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

final _notifications = FlutterLocalNotificationsPlugin();
var _notificationsReady = false;

/// Agenda os avisos do cronômetro como notificações locais (#204). A
/// permissão é pedida aqui, no primeiro "Começar" com avisos; recusada, o
/// cronômetro segue como antes. Com o app aberto, a notificação não aparece
/// (presentAlert/Sound falsos): quem toca é a colher do app. O som é a
/// colher do bundle (ios/Runner/Sounds), duas vezes no fim.
Future<void> scheduleAlerts(
  DateTime start,
  List<AlertNotification> alerts,
) async {
  try {
    if (!_notificationsReady) {
      await _notifications.initialize(
        settings: const InitializationSettings(
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _notificationsReady = true;
    }
    final granted = await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    if (granted != true) return;
    await _notifications.cancelAll();
    for (final (id, alert) in alerts.indexed) {
      await _notifications.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(start.add(alert.after), tz.UTC),
        notificationDetails: NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentAlert: false,
            presentBanner: false,
            presentList: false,
            presentSound: false,
            sound: alert.twice ? 'colher-2x.caf' : 'colher.caf',
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: alert.title,
        body: alert.body,
      );
    }
  } on Object {
    // Sem notificação, o cronômetro segue com a colher do app aberto.
  }
}

/// Cancela os avisos que ainda não tocaram.
Future<void> cancelAlerts() async {
  try {
    await _notifications.cancelAll();
  } on Object {
    // Sem o plugin, não havia o que cancelar.
  }
}

/// O canal da Live Activity (#205), no AppDelegate.swift.
const _liveActivity = MethodChannel('brewdex/live_activity');

/// Abre a Live Activity do preparo (iOS 16.2+; abaixo, o lado nativo
/// ignora).
Future<void> startLiveActivity(LiveBrew brew) => _live('start', {
  'method': brew.method,
  'window': brew.window,
  'startedAt': brew.startedAt.millisecondsSinceEpoch,
  'windowMin': brew.target.min,
  'windowMax': brew.target.max,
  'steps': [
    for (final (:at, :title) in brew.steps) {'at': at, 'title': title},
  ],
  'stepOf': brew.stepOf,
  'stepAt': brew.stepAt,
  'restart': brew.restart,
  'stop': brew.stop,
  'current': 0,
});

/// O "Recomeçar" da atividade (#223): ela volta a contar de [startedAt].
Future<void> restartLiveActivity(DateTime startedAt) =>
    _live('restart', {'startedAt': startedAt.millisecondsSinceEpoch});

/// Os botões da atividade (#223): o lado nativo chama `action` com a ação e
/// a hora do toque, e espera a resposta.
void listenLiveActivity(LiveAction? onAction) {
  _liveActivity.setMethodCallHandler(
    onAction == null
        ? null
        : (call) async {
            if (call.method != 'action') return false;
            final args = call.arguments as Map<Object?, Object?>;
            return await onAction(
              args['action']! as String,
              DateTime.fromMillisecondsSinceEpoch(args['at']! as int),
            );
          },
  );
}

/// A etapa da vez mudou.
Future<void> updateLiveActivity(int current) =>
    _live('update', {'current': current});

/// Fecha a Live Activity.
Future<void> endLiveActivity() => _live('end', null);

Future<void> _live(String method, Map<String, Object?>? arguments) async {
  try {
    await _liveActivity.invokeMethod<void>(method, arguments);
  } on Object {
    // Sem Live Activity, o cronômetro segue igual.
  }
}

/// O login na janela de login do iOS (ASWebAuthenticationSession, #214):
/// abre [url] e devolve o endereço da volta quando ela chega ao esquema
/// [callbackScheme] (`brewdex://`). Cancelada ou sem a janela: uma exceção.
Future<Uri> webAuth(Uri url, String callbackScheme) async => Uri.parse(
  await FlutterWebAuth2.authenticate(
    url: url.toString(),
    callbackUrlScheme: callbackScheme,
  ),
);
