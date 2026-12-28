# BrewDex

Companion para o hobby de café (Flutter Web, local-first, publicado no GitHub Pages). Irmão do [iShinyDex](https://github.com/nunesvictor/ishinydex), de onde vêm a arquitetura e as convenções. Um repositório só, sem backend: os dados ficam no aparelho.

O usuário está aprendendo Flutter: explique as decisões e mantenha `docs/` atualizado quando a arquitetura mudar. Textos, issues e PRs em pt-BR.

## Comandos
- `flutter pub get` gera também as traduções (`lib/l10n/app_localizations*.dart`, fora do git).
- `dart run build_runner build -d`: obrigatório depois de mudar um modelo freezed (os `*.freezed.dart`/`*.g.dart` ficam fora do git).
- `dart format lib test tool` e `flutter analyze`: o CI confere os dois.
- `flutter test --coverage && dart run tool/check_coverage.dart`: gate de 100% de linhas (exclui os arquivos gerados e o `main.dart`).
- `flutter run -d chrome`: roda o app.
- App do iPhone: o workflow Release gera também o `.ipa` (job `ipa`, macOS); ver `docs/ios.md`. Aqui (Linux) não dá para compilar para iOS.
- `tool/build_pages.sh <versão> <base-href> <saída>`: o build do Pages (o CI roda o mesmo). Com `DROPBOX_APP_KEY` no ambiente, o app sai com o sync (no Pages, vem da variável do repositório).
- A versão do Flutter fica só no `pubspec.yaml` (`environment.flutter`); CI, Pages e ambiente de nuvem leem dali.

## Na nuvem (claude.ai/code)
- Ambiente pessoal **`brewdex`** (rede limitada: registros de pacotes + `storage.googleapis.com`). O setup script roda `bash brewdex/tool/cloud_setup.sh`, que instala o Flutter do `pubspec.yaml` em `/opt/flutter` e faz o `pub get`. Faltou algo? Rode o script de novo: é idempotente.
- GitHub (issues, PRs, merge, `workflow_dispatch`) pelo GitHub MCP; push de branch funciona com a credencial da sessão.

## Convenções
- Feature-first: `lib/features/<feature>/{domain,data,presentation}` + `<feature>_providers.dart`; o que é de todas as features fica em `lib/core/` (tema, router, responsive, l10n, widgets).
- Riverpod 3 com providers escritos à mão (sem `riverpod_generator`); `ProviderScope(retry: noRetry)`.
- Testes espelham `lib/` em `test/`; telas testadas em `compactSize` e `expandedSize` (`test/helpers/helpers.dart`).
- Textos da UI nos `.arb` de `lib/l10n/` (en é o modelo, pt traduz), via `context.l10n`. Texto novo nasce nos dois ARBs, com um teste em inglês.
- O BrewDex se apresenta como aplicativo: os textos falam em "aparelho" e "app", nunca em "navegador", "página" ou "site" (#52).
- A paleta é dado (`core/theme/app_palette.dart`); os widgets só leem as cores do tema.
- Dependência entra com a issue que a usa.

## Fluxo
Ver `docs/roadmap/README.md` (seção "Fluxo") e `CONTRIBUTING.md`. Em resumo:
- Issue com tela → **mock** aprovado; issue sem tela → **roteiro** aprovado (comentário na issue). Só então implementar.
- Branch `<n>-<resumo>` a partir da `main` → PR com `Closes #n` e título `tipo: descrição` → CI verde → **o Claude faz o squash merge** (autorizado pelo usuário). Nunca push direto na `main`.
- Se a implementação precisar fugir do aprovado, parar e perguntar.
- Release: workflow **Release** (`tag`, primeiro com `dry_run`), que cria a tag e chama o **Pages**. Merge na `main` não publica nada.
- Plano de cada versão em `docs/roadmap/vX.Y.Z.md`; ideias sem versão em `docs/roadmap/backlog.md`.
