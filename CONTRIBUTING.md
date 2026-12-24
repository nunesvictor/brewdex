# Contribuindo

## Fluxo
1. **Issue** descrevendo o quê e por quê. Cada versão tem um plano em `docs/roadmap/vX.Y.Z.md` com as issues em ordem.
2. **Aprovação antes de implementar:** issue com tela ganha um mock; issue sem tela, um roteiro comentado na própria issue.
3. **Branch** `<número>-<resumo>` a partir da `main` (ex.: `7-lista-de-graos`).
4. **PR** com `Closes #n` na descrição e título no padrão `tipo: descrição`. O tipo vira a categoria nas notas da release:

   | Tipo | Nas notas |
   | --- | --- |
   | `feat` | Novidades |
   | `fix` | Correções |
   | `perf` | Desempenho |
   | `docs` | Documentação |
   | outros (`chore`, `ci`, `test`, `refactor`…) | Manutenção |

5. **CI verde** (formato, análise, testes com 100% de cobertura e o build web) → **squash merge**. A `main` só recebe código por PR.

## Antes do PR
```sh
flutter pub get
dart run build_runner build -d
dart format lib test tool
flutter analyze
flutter test --coverage && dart run tool/check_coverage.dart
```

## Versões e releases
- SemVer com `v` (`v0.1.0`, `v0.2.0-beta.1`). As mudanças acumulam na `main` e saem juntas na release da versão; um bug que atrapalha o uso sai sozinho como patch.
- Antes de publicar, escreva no plano da versão (`docs/roadmap/vX.Y.Z.md`) a seção `## Notas da release`: o resumo da versão e os avisos (um formato de dados novo, por exemplo). O `tool/release.py` põe esse texto no topo das notas; sem a seção, as notas são só os PRs.
- Para publicar: **Actions → Release → Run workflow** com a tag, primeiro com `dry_run` (mostra as notas no log) e depois sem. O workflow roda o `tool/release.py`, que cria a tag na `main` e a release com as notas agrupadas pelos títulos dos PRs, e em seguida chama o **Pages**, que publica a tag.
- Para republicar uma versão: **Actions → Pages → Run workflow** com a tag.

## Ambiente de nuvem (claude.ai/code)
As sessões do BrewDex rodam no ambiente pessoal `brewdex`, cujo setup script é só:

```sh
[ -d brewdex ] && bash brewdex/tool/cloud_setup.sh
```

O `tool/cloud_setup.sh` instala o Flutter da versão de `pubspec.yaml` → `environment.flutter` (a mesma da CI) e roda o `flutter pub get`. Para atualizar o Flutter do projeto, basta mudar essa linha: CI, Pages e nuvem acompanham. A rede é limitada aos registros de pacotes e ao `storage.googleapis.com`, de onde vem o Flutter.
