#!/usr/bin/env bash
# Monta o site do GitHub Pages com o app (Flutter Web).
#
#   tool/build_pages.sh <versão> <base-href> <saída>
#   tool/build_pages.sh v0.1.0 /brewdex/ _site
#
# Roda no workflow Pages, na CI (conferência do build) e na máquina (precisa
# do Flutter no PATH). Adaptado do iShinyDex, sem catálogo nem demonstração.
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
flutter build web --release --wasm --no-web-resources-cdn \
  --base-href "$base_href" "${names[@]}" \
  --dart-define=APP_VERSION="$version"

rm -rf "$out"
mkdir -p "$out"
cp -r build/web/. "$out"/
echo "site em $out (versão $version)"
