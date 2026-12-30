import 'dart:async';
import 'dart:math';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/config/app_url.dart';
import 'package:brewdex/core/config/dropbox.dart';
import 'package:brewdex/core/platform/native.dart' as native;
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:brewdex/features/local/data/local_store.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/sync/data/dropbox_client.dart';
import 'package:brewdex/features/sync/data/sync_session.dart';
import 'package:brewdex/features/sync/domain/sync_engine.dart';
import 'package:brewdex/features/sync/domain/sync_problem.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre uma URL fora do app (o `launchUrl` do `url_launcher`).
typedef UrlLauncher = Future<bool> Function(Uri url, {LaunchMode mode});

/// A página do app no navegador: o endereço atual, sair para outro (o login
/// do Dropbox) e trocar o da barra sem recarregar. Nos testes, um falso.
///
/// No app do iPhone ([inPage] falso) não há página: o login do Dropbox abre
/// na janela de login do iOS ([authenticate], #214), e [open] abre uma URL
/// fora do app (o plano B do login, pelo código colado, #193).
class Browser {
  const Browser({
    this.inPage = kIsWeb,
    this.launch = launchUrl,
    this.authenticate = native.webAuth,
  });

  final bool inPage;
  final UrlLauncher launch;

  /// Abre a URL na janela de login do iOS e devolve o endereço da volta
  /// (no esquema dado). Cancelada ou sem a janela: uma exceção.
  final Future<Uri> Function(Uri url, String callbackScheme) authenticate;

  Uri get page => Uri.base;

  Future<void> open(Uri url) async {
    if (inPage) return browser.openUrl(url.toString());
    await launch(url, mode: LaunchMode.externalApplication);
  }

  /// Fora da página, não há barra de endereço: nada a trocar.
  void replace(Uri url) {
    if (inPage) browser.replaceUrl(url.toString());
  }
}

final browserProvider = Provider<Browser>((ref) => const Browser());

/// Onde fica o id deste aparelho: numa chave própria, para sobreviver ao
/// "Desconectar".
final deviceStorageProvider = Provider<LocalStore>(
  (ref) => const PrefsLocalStore(key: 'brewdex.device'),
);

/// O id deste aparelho, criado no primeiro sync: 16 caracteres aleatórios.
Future<String> deviceId(LocalStore storage, {Random? random}) async {
  if (await storage.read() case final id?) return id;
  final rng = random ?? Random.secure();
  const digits = '0123456789abcdef';
  final id = String.fromCharCodes([
    for (var i = 0; i < 16; i++) digits.codeUnitAt(rng.nextInt(16)),
  ]);
  await storage.write(id);
  return id;
}

/// A conexão com o Dropbox, fora do documento de dados.
final syncSessionStoreProvider = Provider<SyncSessionStore>(
  (ref) => SyncSessionStore(const PrefsLocalStore(key: 'brewdex.sync')),
);

/// O cliente HTTP das chamadas ao Dropbox. Nos testes, o Dropbox falso.
final syncDioProvider = Provider<Dio>((ref) => Dio());

enum SyncPhase {
  /// Sem Dropbox: os dados ficam só no aparelho.
  off,

  /// Conectado e em dia.
  idle,
  syncing,

  /// Sem conexão: as mudanças ficam no aparelho até a próxima vez.
  offline,

  /// Falhou ([SyncState.error] diz o motivo).
  error,
}

/// Quanto há em cada lado, para a escolha da primeira conexão.
typedef FirstSyncChoice = ({BrewDataCounts remote, BrewDataCounts local});

class SyncState {
  const SyncState({
    this.phase = SyncPhase.off,
    this.account,
    this.lastSync,
    this.error,
    this.connected = false,
    this.firstSync,
    this.pulls = 0,
    this.awaitingCode = false,
  });

  final SyncPhase phase;
  final String? account;
  final DateTime? lastSync;
  final SyncProblem? error;
  final bool connected;

  /// Primeira conexão com dados nos dois lados: espera a escolha
  /// ([SyncController.resolveFirstSync]).
  final FirstSyncChoice? firstSync;

  /// Quantos syncs trouxeram mudanças de outro aparelho (#45: cada aumento
  /// é um aviso).
  final int pulls;

  /// App do iPhone: o login do Dropbox foi aberto no navegador e espera o
  /// código que a pessoa cola ([SyncController.pasteCode]).
  final bool awaitingCode;

  SyncState copyWith({
    SyncPhase? phase,
    String? account,
    DateTime? lastSync,
    SyncProblem? error,
    FirstSyncChoice? firstSync,
    int? pulls,
  }) => SyncState(
    phase: phase ?? this.phase,
    account: account ?? this.account,
    lastSync: lastSync ?? this.lastSync,
    error: error,
    connected: connected,
    firstSync: firstSync,
    pulls: pulls ?? this.pulls,
  );
}

/// O build tem sync: tem a App key do Dropbox.
final syncAvailableProvider = Provider<bool>(
  (ref) => ref.watch(dropboxAppKeyProvider) != null,
);

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

/// O sync com o Dropbox visto pela interface: conectar (login), sincronizar
/// (ao abrir o app, ao voltar para ele, depois de mudanças e quando pedido,
/// #45) e desconectar. Como o do iShinyDex. No app do iPhone, o login volta
/// pela janela de login do iOS (#214), com o código colado de plano B (#193).
class SyncController extends Notifier<SyncState> {
  /// O esquema que a janela de login do iOS espera.
  static const appScheme = 'brewdex';

  /// Espera depois de uma mudança antes de sincronizar: uma rajada de
  /// mudanças vira um sync só.
  static const changeDelay = Duration(seconds: 3);

  bool _running = false;
  bool _again = false;
  Timer? _debounce;

  /// Muda a cada Desconectar: um sync que começou antes não mexe no estado
  /// de depois (#53).
  int _connection = 0;
  DropboxClient? _client;

  @override
  SyncState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const SyncState();
  }

  String get _appKey => ref.read(dropboxAppKeyProvider)!;
  SyncSessionStore get _store => ref.read(syncSessionStoreProvider);
  Browser get _browser => ref.read(browserProvider);

  /// Para onde o login do app do iPhone volta (#214): a página `oauth.html`
  /// do app publicado (`web/oauth.html`), que só repassa o código para
  /// `brewdex://oauth`, onde a janela de login do iOS o pega. O Dropbox só
  /// aceita voltar para HTTPS cadastrado no console. Sem o endereço do app
  /// no build, `null`: o login vai direto pelo código.
  Uri? get appRedirect => ref.read(appUrlProvider)?.resolve('oauth.html');

  /// A página do app, sem consulta nem rota: para onde o login volta.
  Uri get redirectUri {
    final page = _browser.page;
    return Uri(
      scheme: page.scheme,
      host: page.host,
      port: page.hasPort ? page.port : null,
      path: page.path,
    );
  }

  /// No PWA, o login volta para a página do app; no app do iPhone, por
  /// [appRedirect]. Pelo código ([code], o plano B), sem volta: o Dropbox
  /// mostra o código para colar.
  DropboxLogin _login({bool code = false}) => DropboxLogin(
    dio: ref.read(syncDioProvider),
    store: _store,
    appKey: _appKey,
    redirectUri: switch ((_browser.inPage, code)) {
      (true, _) => redirectUri.toString(),
      (false, false) => appRedirect?.toString(),
      (false, true) => null,
    },
  );

  /// Na abertura do app: conclui um login que voltou do Dropbox, liga o
  /// sync e sincroniza. Sem Dropbox neste build, não faz nada.
  Future<void> start() async {
    if (!ref.read(syncAvailableProvider)) return;
    var connecting = false;
    try {
      connecting = await _login().finish(_browser.page);
    } on Exception catch (error) {
      _browser.replace(redirectUri);
      state = SyncState(phase: SyncPhase.error, error: _loginProblem(error));
      ref.read(routerProvider).go(Routes.sync);
      return;
    }
    if (connecting) _browser.replace(redirectUri);
    await _resume(connecting: connecting);
  }

  /// Com a sessão gravada: liga o sync e sincroniza (na primeira conexão,
  /// [_firstSync]). Sem sessão, nada; no app do iPhone com um login aberto,
  /// a tela volta a pedir o código (o iOS pode ter fechado o app enquanto a
  /// pessoa estava no Dropbox).
  Future<void> _resume({required bool connecting}) async {
    final session = await _store.read();
    if (!session.connected) {
      if (!_browser.inPage && session.verifier != null) {
        state = const SyncState(awaitingCode: true);
      }
      return;
    }
    ref.read(brewDataProvider.notifier).onChanged = _onLocalChange;
    state = SyncState(
      phase: SyncPhase.idle,
      account: session.account,
      lastSync: session.lastSync,
      connected: true,
    );
    if (connecting) {
      ref.read(routerProvider).go(Routes.sync);
      await _firstSync();
    } else {
      await sync();
    }
  }

  /// Uma mudança no aparelho: sincroniza daqui a [changeDelay].
  void _onLocalChange() {
    _debounce?.cancel();
    _debounce = Timer(changeDelay, () => unawaited(sync()));
  }

  /// Do login, o problema já diz o que houve (recusado, outro aparelho); se
  /// o Dropbox recusou o código, vale o motivo dele.
  static SyncProblem _loginProblem(Exception error) => switch (error) {
    DropboxAuthException(:final problem?) => problem,
    DropboxAuthException(:final message) => SyncProblem.loginRefused(message),
    _ => _problem(error),
  };

  /// Sai para o login do Dropbox (o app recarrega na volta: ver [start]).
  /// No app do iPhone, o login abre na janela de login do iOS e volta
  /// sozinho (#214); cancelado ou sem a janela, a tela oferece o código
  /// (o plano B, [connectWithCode]).
  Future<void> connect() async {
    if (!_browser.inPage && appRedirect == null) {
      await connectWithCode();
      return;
    }
    final login = _login();
    final url = await login.begin();
    if (_browser.inPage) {
      await _browser.open(url);
      return;
    }
    final Uri back;
    try {
      back = await _browser.authenticate(url, appScheme);
    } on Object {
      await _store.write(const SyncSession());
      state = const SyncState(awaitingCode: true);
      return;
    }
    try {
      if (!await login.finish(back)) {
        state = const SyncState(awaitingCode: true);
        return;
      }
    } on Exception catch (error) {
      state = SyncState(phase: SyncPhase.error, error: _loginProblem(error));
      return;
    }
    await _resume(connecting: true);
  }

  /// O plano B do app do iPhone (#193): o login abre fora do app, sem
  /// volta, e o Dropbox mostra o código para colar.
  Future<void> connectWithCode() async {
    final url = await _login(code: true).begin();
    state = const SyncState(awaitingCode: true);
    await _browser.open(url);
  }

  /// App do iPhone: conclui o login com o código que a pessoa colou. Código
  /// recusado → o motivo na tela, ainda esperando o código.
  Future<void> pasteCode(String code) async {
    try {
      await _login(code: true).finishWithCode(code);
    } on Exception catch (error) {
      state = SyncState(
        phase: SyncPhase.error,
        error: _loginProblem(error),
        awaitingCode: true,
      );
      return;
    }
    await _resume(connecting: true);
  }

  /// Desiste do login que esperava o código.
  Future<void> cancelCode() async {
    await _store.write(const SyncSession());
    state = const SyncState();
  }

  /// Esquece a conexão; os dados continuam no aparelho e no Dropbox.
  Future<void> disconnect() async {
    _connection++;
    _debounce?.cancel();
    _client = null;
    ref.read(brewDataProvider.notifier).onChanged = null;
    await _store.write(const SyncSession());
    state = const SyncState();
  }

  /// Logo depois de conectar: busca o nome da conta e, se houver dados nos
  /// dois lados, pergunta o que fazer ([SyncState.firstSync]).
  Future<void> _firstSync() async {
    if (!await _localReady()) return;
    state = state.copyWith(phase: SyncPhase.syncing);
    try {
      final client = await _clientFor();
      final account = await client.accountName();
      final session = await _store.read();
      await _store.write(
        SyncSession(refreshToken: session.refreshToken, account: account),
      );
      final remote = await client.download();
      final local = ref.read(brewDataProvider.notifier).file;
      if (remote != null && _hasRecords(local)) {
        final remoteFile = readRemote(remote.bytes);
        if (!SyncEngine.sameData(local, remoteFile)) {
          state = state.copyWith(
            phase: SyncPhase.idle,
            account: account,
            firstSync: (
              remote: countData(remoteFile.data),
              local: countData(local.data),
            ),
          );
          return;
        }
      }
      state = state.copyWith(account: account);
    } on Exception catch (error) {
      _fail(error);
      return;
    }
    await sync(notify: false);
  }

  static bool _hasRecords(BrewFile file) =>
      file.data.grinders.isNotEmpty ||
      file.data.beans.isNotEmpty ||
      file.data.shots.isNotEmpty ||
      file.data.milks.isNotEmpty;

  /// Os dados do aparelho carregaram. Ilegíveis (ou de uma versão mais
  /// nova), não há o que sincronizar: a tela de dados já avisa (#53).
  Future<bool> _localReady() async {
    try {
      await ref.read(brewDataProvider.future);
      return true;
    } on Object {
      return false;
    }
  }

  /// A escolha da primeira conexão; `null` cancela (desconecta).
  Future<void> resolveFirstSync(FirstSync? mode) async {
    if (mode == null) return await disconnect();
    state = state.copyWith();
    await sync(mode: mode, notify: false);
  }

  /// Um sync agora. Se já houver um em andamento, outro roda logo depois
  /// (para levar o que mudou no meio). Se trouxer mudanças de outro
  /// aparelho, conta em [SyncState.pulls], exceto com [notify] falso (a
  /// primeira conexão, em que a escolha foi da pessoa).
  Future<void> sync({
    FirstSync mode = FirstSync.merge,
    bool notify = true,
  }) async {
    if (!state.connected) return;
    // A primeira conexão espera a escolha: um sync antes dela juntaria os
    // dois lados, e "usar só os do Dropbox" já não desfaria a junção (#53).
    if (state.firstSync != null) return;
    if (!await _localReady()) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    _debounce?.cancel();
    final connection = _connection;
    state = state.copyWith(phase: SyncPhase.syncing);
    try {
      final now = ref.read(clockProvider);
      final engine = SyncEngine(
        client: await _clientFor(),
        target: _LocalTarget(ref),
        device: await deviceId(ref.read(deviceStorageProvider)),
        now: now,
      );
      var current = mode;
      var pulled = false;
      do {
        _again = false;
        final result = await engine.sync(mode: current);
        if (result.pulled) pulled = true;
        current = FirstSync.merge;
      } while (_again);
      // Desconectado no meio: o estado e a sessão já são os de desligado.
      if (connection != _connection) return;
      final at = now();
      final session = await _store.read();
      await _store.write(
        SyncSession(
          refreshToken: session.refreshToken,
          account: session.account,
          lastSync: at,
        ),
      );
      state = state.copyWith(
        phase: SyncPhase.idle,
        lastSync: at,
        pulls: pulled && notify ? state.pulls + 1 : null,
      );
    } on Exception catch (error) {
      if (connection == _connection) _fail(error);
    } finally {
      _running = false;
    }
  }

  Future<DropboxClient> _clientFor() async => _client ??= DropboxClient(
    ref.read(syncDioProvider),
    appKey: _appKey,
    refreshToken: (await _store.read()).refreshToken!,
    now: ref.read(clockProvider),
  );

  void _fail(Exception error) {
    if (error is DropboxAuthException) _client = null;
    state = state.copyWith(
      phase: error is DropboxOfflineException
          ? SyncPhase.offline
          : SyncPhase.error,
      error: _problem(error),
    );
  }

  static SyncProblem _problem(Exception error) => switch (error) {
    DropboxAuthException() => const SyncProblem(SyncProblemKind.accessExpired),
    DropboxOfflineException() => const SyncProblem(SyncProblemKind.offline),
    DataFailure(problem: DataProblem.newerVersion) => const SyncProblem(
      SyncProblemKind.newerData,
    ),
    DataFailure() => const SyncProblem(SyncProblemKind.unreadableData),
    _ => SyncProblem(SyncProblemKind.failed, '$error'),
  };
}

/// Os dados do aparelho para o [SyncEngine]: o `BrewDataNotifier`, que
/// atualiza as telas.
class _LocalTarget implements SyncTarget {
  _LocalTarget(this._ref);

  final Ref _ref;

  BrewDataNotifier get _notifier => _ref.read(brewDataProvider.notifier);

  @override
  BrewFile currentFile() => _notifier.file;

  @override
  Future<void> apply(BrewFile file, {required bool merge}) =>
      _notifier.applyRemote(file, merge: merge);

  @override
  Future<void> markSynced(String device, DateTime at) =>
      _notifier.markSynced(device, at);
}
