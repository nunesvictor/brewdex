#!/usr/bin/env python3
"""Monta a fonte do app do iPhone para o BariStore (#201): um JSON no formato
AltSource, o do AltStore. O BariStore só oferece atualização de app que veio
de uma fonte. Dela, ele lê a PRIMEIRA entrada de `versions` e a compara com
a versão instalada, por semver: por isso a mais nova vem primeiro.

    tool/altsource.py --tag v1.1.1 --size 9025826 \\
        --previous altsource.json --out altsource.json

Roda no workflow iOS (.ipa), depois de anexar o .ipa à release, e grava no
branch `altsource`. O endereço da fonte não muda:
https://raw.githubusercontent.com/nunesvictor/brewdex/altsource/altsource.json
Como no iShinyDex (ishinydex#336).
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO = "nunesvictor/brewdex"
BUNDLE_ID = "dev.nunesvictor.brewdex"
# O IPHONEOS_DEPLOYMENT_TARGET do ios/Runner.xcodeproj.
MIN_OS = "15.0"
# Quantas versões a fonte guarda.
KEEP = 10
# O ícone claro, o do app instalado (#192).
ICON = (
    f"https://raw.githubusercontent.com/{REPO}/main/ios/Runner/"
    "Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png"
)
# A crema da paleta (tool/icon/generate_icons.py).
TINT = "#C08043"
SEMVER = re.compile(
    r"^v?(?P<major>0|[1-9]\d*)\.(?P<minor>0|[1-9]\d*)\.(?P<patch>0|[1-9]\d*)"
    r"(?:-(?P<pre>[0-9A-Za-z.-]+))?$"
)

DESCRIPTION = (
    "O diário do seu café: grãos, moedores, extrações e o ajuste da receita, "
    "do espresso ao coado e à prensa francesa. Os dados ficam no aparelho; o "
    "sync pelo Dropbox é opcional."
)


def semver_key(version: str) -> tuple:
    """A ordem do semver: a final vem depois das pré-releases dela, e as
    partes numéricas da pré-release comparam como números."""
    match = SEMVER.match(version)
    if not match:
        raise ValueError(f"versão fora do semver: {version}")
    core = tuple(int(match[part]) for part in ("major", "minor", "patch"))
    pre = match["pre"]
    if pre is None:
        return (*core, 1, ())
    parts = tuple(
        (0, int(part), "") if part.isdigit() else (1, 0, part)
        for part in pre.split(".")
    )
    return (*core, 0, parts)


def app_entry(versions: list[dict]) -> dict:
    return {
        "name": "BrewDex",
        "bundleIdentifier": BUNDLE_ID,
        "developerName": "Victor Nunes",
        "subtitle": "O diário do seu café",
        "localizedDescription": DESCRIPTION,
        "iconURL": ICON,
        "tintColor": TINT,
        "category": "lifestyle",
        "screenshots": [],
        "versions": versions,
        "appPermissions": {"entitlements": [], "privacy": {}},
    }


def version_entry(tag: str, size: int, date: str) -> dict:
    return {
        "version": tag.removeprefix("v"),
        "date": date,
        "localizedDescription": (
            f"Notas da versão: https://github.com/{REPO}/releases/tag/{tag}"
        ),
        "downloadURL": (
            f"https://github.com/{REPO}/releases/download/{tag}/"
            f"brewdex-{tag}-ios.ipa"
        ),
        "size": size,
        "minOSVersion": MIN_OS,
    }


def build(previous: dict | None, tag: str, size: int, date: str) -> dict:
    """A fonte com a versão de [tag]: troca a entrada da mesma versão (um
    .ipa gerado de novo) e mantém as [KEEP] mais novas, da mais nova para a
    mais antiga."""
    new = version_entry(tag, size, date)
    old = []
    if previous:
        for app in previous.get("apps", []):
            if app.get("bundleIdentifier") == BUNDLE_ID:
                old = app.get("versions", [])
    versions = [v for v in old if v.get("version") != new["version"]]
    versions.append(new)
    versions.sort(key=lambda v: semver_key(v["version"]), reverse=True)
    return {
        "name": "BrewDex",
        "identifier": f"{BUNDLE_ID}.source",
        "subtitle": "O app do iPhone do BrewDex",
        "iconURL": ICON,
        "website": f"https://github.com/{REPO}",
        "tintColor": TINT,
        "apps": [app_entry(versions[:KEEP])],
        "news": [],
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--tag", required=True, help="a tag, ex.: v1.1.1")
    parser.add_argument("--size", required=True, type=int, help="bytes do .ipa")
    parser.add_argument("--previous", type=Path, help="a fonte de antes")
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--date", help="ISO 8601 (padrão: agora, em UTC)")
    args = parser.parse_args(argv)
    if not SEMVER.match(args.tag):
        print(f"erro: {args.tag} não é uma versão (vX.Y.Z)", file=sys.stderr)
        return 1
    previous = None
    if args.previous and args.previous.exists():
        previous = json.loads(args.previous.read_text(encoding="utf-8"))
    date = args.date or datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    source = build(previous, args.tag, args.size, date)
    args.out.write_text(
        json.dumps(source, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
