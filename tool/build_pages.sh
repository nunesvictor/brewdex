#!/usr/bin/env bash
# Monta o site do GitHub Pages com o app (Flutter Web).
#
#   tool/build_pages.sh <versão> <base-href> <saída>
#   tool/build_pages.sh v0.1.0 /brewdex/ _site
#
# Roda no workflow Pages, na CI (conferência do build) e na máquina (precisa
# do Flutter no PATH). Adaptado do iShinyDex, sem catálogo nem demonstração.
#
# DROPBOX_APP_KEY (ambiente, opcional): a App key do app do Dropbox de quem
# publica (#44). Com ela, o app ganha o sync; sem ela, sai sem. Cada cópia
# do projeto usa o próprio app do Dropbox.
set -euo pipefail

version="$1"
base_href="$2"
out="$(realpath -m "$3")"
root="$(cd "$(dirname "$0")/.." && pwd)"

# Nenhum endereço fixo: o app carrega tudo do endereço onde está, e uma cópia
# do projeto nunca pode depender do Pages do mantenedor.
if grep -rn "github\.io" "$root/lib" "$root/web"; then
  echo "erro: endereço do GitHub Pages fixo no código (acima)" >&2
  exit 1
fi

# --build-name/--build-number só com SemVer: v0.1.0 vira 0.1.0 e 100.
names=()
if [[ "$version" =~ ^v?([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
  major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}"
  names=(--build-name="$major.$minor.$patch"
         --build-number="$((major * 10000 + minor * 100 + patch))")
fi

cd "$root"
flutter pub get
# O código gerado dos modelos (freezed/json_serializable) fica fora do git.
dart run build_runner build -d
# --wasm: mais rápido nos navegadores que aceitam (cai no JS nos outros).
# --no-web-resources-cdn: o motor vai junto no site em vez de vir do
# www.gstatic.com, como no iShinyDex.
# Build limpo: o flutter build não apaga a v/ de um build anterior.
rm -rf build/web
flutter build web --release --wasm --no-web-resources-cdn \
  --base-href "$base_href" "${names[@]}" \
  --dart-define=APP_VERSION="$version" \
  --dart-define=DROPBOX_APP_KEY="${DROPBOX_APP_KEY:-}"

# Cache offline (#34, como no iShinyDex): o app (main.dart.*, assets/ e o
# motor canvaskit/) vai para v/<hash>/, e o hash do build entra no
# flutter_bootstrap.js e no sw.js. Um endereço por versão: o service worker
# guarda esses arquivos sem nunca servir um velho no lugar de um novo.
web=build/web
hash=$({ find "$web" -maxdepth 1 -type f -name 'main.dart.*' -print0
         find "$web/assets" "$web/canvaskit" -type f -print0; } \
       | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12)
mkdir -p "$web/v/$hash"
mv "$web"/main.dart.* "$web/assets" "$web/canvaskit" "$web/v/$hash/"
sed -i "s/__BUILD_VERSION__/$hash/" "$web/flutter_bootstrap.js" "$web/sw.js"
grep -q "'$hash'" "$web/flutter_bootstrap.js"
grep -q "'$hash'" "$web/sw.js"

# Com a App key no ambiente, ela precisa estar no app (no iShinyDex, #71,
# faltou repassá-la ao build e o Pages saiu sem sync, sem erro nenhum).
if [ -n "${DROPBOX_APP_KEY:-}" ] &&
  ! grep -qF "$DROPBOX_APP_KEY" "$web/v/$hash/main.dart.js"; then
  echo "erro: a DROPBOX_APP_KEY não chegou ao app" >&2
  exit 1
fi

rm -rf "$out"
mkdir -p "$out"
cp -r "$web"/. "$out"/
echo "site em $out (versão $version, build $hash)"
