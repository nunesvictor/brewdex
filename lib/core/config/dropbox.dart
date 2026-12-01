import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A App key do app do Dropbox de quem publica, passada pelo
/// `tool/build_pages.sh` com `--dart-define=DROPBOX_APP_KEY=...` (#44). É
/// pública: o login PKCE dispensa o App secret. Sem ela (no `flutter run`, ou
/// numa cópia do projeto sem app no Dropbox), o build não tem sync.
const _dropboxAppKey = String.fromEnvironment('DROPBOX_APP_KEY');

/// A App key, ou `null` quando o build não tem sync. Nos testes, à vontade.
final dropboxAppKeyProvider = Provider<String?>(
  (ref) => _dropboxAppKey.isEmpty ? null : _dropboxAppKey,
);
