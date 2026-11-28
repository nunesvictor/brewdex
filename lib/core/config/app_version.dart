/// A versão publicada (a tag, como `v0.1.0`), passada pelo
/// `tool/build_pages.sh` com `--dart-define=APP_VERSION=...`. No
/// `flutter run`, "dev".
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: 'dev');
