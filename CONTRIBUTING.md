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
dart format lib test tool
flutter analyze
flutter test --coverage && dart run tool/check_coverage.dart
```

## Versões e releases
- SemVer com `v` (`v0.1.0`, `v0.2.0-beta.1`). As mudanças acumulam na `main` e saem juntas na release da versão; um bug que atrapalha o uso sai sozinho como patch.
- Para publicar: **Actions → Release → Run workflow** com a tag, primeiro com `dry_run` (mostra as notas no log) e depois sem. O workflow roda o `tool/release.py`, que cria a tag na `main` e a release com as notas agrupadas pelos títulos dos PRs, e em seguida chama o **Pages**, que publica a tag.
- Para republicar uma versão: **Actions → Pages → Run workflow** com a tag.
