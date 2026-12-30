import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O endereço do app publicado (o PWA), passado ao build do app do iPhone
/// com `--dart-define=APP_URL=...` pelo `ipa.yml`, que o monta a partir do
/// repositório (#214). Nenhum endereço fica fixo no código: uma cópia do
/// projeto usa o próprio Pages. Sem ele (no `flutter run`), vazio.
const _appUrl = String.fromEnvironment('APP_URL');

/// O endereço do app publicado, ou `null` sem ele. Nos testes, à vontade.
final appUrlProvider = Provider<Uri?>(
  (ref) => _appUrl.isEmpty ? null : Uri.parse(_appUrl),
);
