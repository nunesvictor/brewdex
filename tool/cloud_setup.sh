#!/usr/bin/env bash
# Prepara uma sessão do Claude Code na nuvem (claude.ai/code) para o BrewDex:
# só o Flutter, na versão do pubspec.yaml (environment.flutter), a mesma da
# CI. Adaptado do tool/cloud_setup.sh do iShinyDex, sem Python nem Postgres.
#
# Roda sozinho no "Setup script" do ambiente `brewdex` (ver CONTRIBUTING.md),
# a partir da pasta onde a nuvem clona os repositórios:
#   [ -d brewdex ] && bash brewdex/tool/cloud_setup.sh
# Ou à mão, numa sessão: bash tool/cloud_setup.sh
# Idempotente: com o Flutter certo já instalado, só confere e segue.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
FLUTTER_HOME=/opt/flutter

# A versão do Flutter: a linha `flutter: X.Y.Z` do bloco environment.
FLUTTER_VERSION=$(sed -nE 's/^  flutter: *([0-9][0-9.]*) *$/\1/p' "$root/pubspec.yaml")
if [ -z "$FLUTTER_VERSION" ]; then
  echo "erro: environment.flutter não encontrado no pubspec.yaml" >&2
  exit 1
fi

# O pacote oficial (storage.googleapis.com) em vez de um clone do
# repositório do Flutter, que o proxy da nuvem não libera.
if ! "$FLUTTER_HOME/bin/flutter" --version 2>/dev/null | grep -q "Flutter $FLUTTER_VERSION "; then
  rm -rf "$FLUTTER_HOME"
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_$FLUTTER_VERSION-stable.tar.xz" \
    | tar -xJ -C "$(dirname "$FLUTTER_HOME")"
fi
# O pacote vem com outro dono; sem a exceção, o git recusa o repositório do SDK.
git config --global --get-all safe.directory | grep -qx "$FLUTTER_HOME" \
  || git config --global --add safe.directory "$FLUTTER_HOME"
ln -sf "$FLUTTER_HOME/bin/flutter" "$FLUTTER_HOME/bin/dart" /usr/local/bin/
flutter --disable-analytics >/dev/null
flutter precache --web >/dev/null

# Dependências, traduções e o código dos modelos, tudo gerado (fora do git).
(cd "$root" && flutter pub get >/dev/null && dart run build_runner build -d >/dev/null)

echo "Ambiente pronto: $(flutter --version 2>/dev/null | head -1)"
