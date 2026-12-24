#!/usr/bin/env python3
"""Cria uma release do BrewDex: a tag na `main` e a release do GitHub, com as
notas agrupadas pelo prefixo do título dos PRs (feat, fix...). No topo das
notas vai a seção "## Notas da release" do plano da versão
(`docs/roadmap/vX.Y.Z.md`), quando houver: o resumo e os avisos, como o de
um formato de dados novo.

    tool/release.py v0.1.0 --dry-run   # confere tudo e mostra as notas
    tool/release.py v0.1.0             # cria a tag, faz o push e a release

Roda no workflow Release (o caminho normal) e também na máquina. Usa só o
`git` e o `gh` (autenticado). Adaptado do iShinyDex, com um repositório só.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "nunesvictor/brewdex"
SEMVER = re.compile(
    r"^v(?P<major>0|[1-9]\d*)\.(?P<minor>0|[1-9]\d*)\.(?P<patch>0|[1-9]\d*)"
    r"(?:-(?P<pre>[0-9A-Za-z.-]+))?$"
)
CATEGORIES = [
    ("feat", "Novidades"),
    ("fix", "Correções"),
    ("perf", "Desempenho"),
    ("docs", "Documentação"),
]
OTHER = "Manutenção"
OPENING = "## Notas da release"
PR_LINE = re.compile(r"^\* (?P<type>[a-z]+)(?:\([^)]*\))?!?:")


def run(*args: str) -> str:
    return subprocess.run(
        args, cwd=ROOT, check=True, capture_output=True, text=True
    ).stdout.strip()


def fail(message: str) -> None:
    sys.exit(f"erro: {message}")


def version_key(tag: str) -> tuple:
    """Ordem SemVer: o pré-release vem antes da versão final."""
    m = SEMVER.match(tag)
    assert m
    pre = m["pre"]
    pre_key = (
        (1,)
        if pre is None
        else (0, *((0, int(p)) if p.isdigit() else (1, p) for p in pre.split(".")))
    )
    return (int(m["major"]), int(m["minor"]), int(m["patch"]), pre_key)


def previous_tag(new: str) -> str | None:
    """Release anterior: para uma versão final, a última final (as notas
    cobrem todos os pré-releases); para um pré-release, a última tag."""
    tags = [t for t in run("git", "tag", "--list", "v*").split() if SEMVER.match(t)]
    final = SEMVER.match(new)["pre"] is None  # type: ignore[index]
    older = [
        t
        for t in tags
        if version_key(t) < version_key(new)
        and (not final or SEMVER.match(t)["pre"] is None)  # type: ignore[index]
    ]
    return max(older, key=version_key) if older else None


def main_commit() -> str:
    """O commit da release: o HEAD, que precisa ser a `origin/main`."""
    run("git", "fetch", "--quiet", "--tags", "origin")
    if run("git", "status", "--porcelain", "--untracked-files=no"):
        fail("há mudanças não commitadas")
    head = run("git", "rev-parse", "HEAD")
    if head != run("git", "rev-parse", "origin/main"):
        fail("o HEAD não é a origin/main: faça checkout da main atualizada")
    return head


def plan_path(tag: str) -> Path:
    """O plano da versão: um pré-release usa o da versão final."""
    m = SEMVER.match(tag)
    assert m
    return ROOT / "docs" / "roadmap" / f"v{m['major']}.{m['minor']}.{m['patch']}.md"


def opening(plan: str) -> str:
    """A seção "## Notas da release" do plano, sem o título, até o próximo
    "## ". Vazia quando o plano não tem a seção."""
    lines = plan.splitlines()
    try:
        start = lines.index(OPENING) + 1
    except ValueError:
        return ""
    end = next(
        (i for i in range(start, len(lines)) if lines[i].startswith("## ")),
        len(lines),
    )
    return "\n".join(lines[start:end]).strip()


def notes(tag: str, previous: str | None, sha: str) -> str:
    """Notas da release: os PRs desde a anterior, por categoria."""
    args = [
        "gh", "api", f"repos/{REPO}/releases/generate-notes",
        "-f", f"tag_name={tag}", "-f", f"target_commitish={sha}",
        "--jq", ".body",
    ]  # fmt: skip
    if previous:
        args += ["-f", f"previous_tag_name={previous}"]
    groups: dict[str, list[str]] = {}
    for line in run(*args).splitlines():
        if not line.startswith("* ") or "made their first contribution" in line:
            continue
        m = PR_LINE.match(line)
        kind = dict(CATEGORIES).get(m["type"] if m else "", OTHER)
        groups.setdefault(kind, []).append(line)
    path = plan_path(tag)
    intro = opening(path.read_text(encoding="utf-8")) if path.exists() else ""
    lines: list[str] = [intro, ""] if intro else []
    if not groups:
        lines.append("Sem PRs desde a release anterior.")
        return "\n".join(lines).strip()
    for kind in [label for _, label in CATEGORIES] + [OTHER]:
        if kind in groups:
            lines += [f"## {kind}", *groups[kind], ""]
    if previous:
        lines.append(f"Todas as mudanças: https://github.com/{REPO}/compare/{previous}...{tag}")
    return "\n".join(lines).strip()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("tag", help="ex.: v0.1.0 ou v0.2.0-beta.1")
    parser.add_argument("--dry-run", action="store_true", help="não cria nada")
    args = parser.parse_args()
    tag: str = args.tag
    if not SEMVER.match(tag):
        fail(f"{tag} não é SemVer com 'v' (ex.: v0.1.0, v0.2.0-beta.1)")

    sha = main_commit()
    if run("git", "ls-remote", "--tags", "origin", f"refs/tags/{tag}"):
        fail(f"a tag {tag} já existe")
    previous = previous_tag(tag)
    body = notes(tag, previous, sha)
    prerelease = SEMVER.match(tag)["pre"] is not None  # type: ignore[index]

    print(f"Release {tag}{' (pré-release)' if prerelease else ''} em {sha[:7]}")
    print(f"Anterior: {previous or '(nenhuma)'}")
    print("\n" + body + "\n")
    if args.dry_run:
        print("--dry-run: nada foi criado.")
        return

    run("git", "tag", "-a", tag, "-m", f"BrewDex {tag}", sha)
    run("git", "push", "--quiet", "origin", tag)
    print(f"tag {tag} criada")

    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False) as f:
        f.write(body)
    release = ["gh", "release", "create", tag, "--verify-tag", "--title", tag]
    release += ["--notes-file", f.name]
    if prerelease:
        release.append("--prerelease")
    print(run(*release))


if __name__ == "__main__":
    main()
