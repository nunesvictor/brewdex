# BrewDex — a ideia

Companion para o hobby de café: um diário pessoal de grãos, preparos e degustações. É o "irmão" do [iShinyDex](https://github.com/nunesvictor/ishinydex) e reaproveita a arquitetura e as convenções de lá.

> Contexto para o Claude: o autor está aprendendo Flutter, então explique as decisões. Textos, issues e PRs em pt-BR.

## Proposta

Guardar o que dá trabalho lembrar: qual grão está aberto e há quanto tempo foi torrado, a receita e a regulagem do moedor que funcionaram para cada grão, e o que se achou de cada xícara.

## O que vem do iShinyDex

- **Local-first, sem servidor:** Flutter Web publicado no GitHub Pages, dados no aparelho e sync opcional pelo Dropbox. Custo zero e nada de conta para criar.
- **Frontend:** organizado por feature (feature-first), Riverpod escrito à mão, 100% de cobertura e telas testadas em `compactSize` e `expandedSize`.
- **Infra e fluxo:** workflow do Pages, release por tag com SemVer, issue → branch `<n>-<resumo>` → PR com `Closes #n` → squash merge, títulos de PR no padrão `tipo: descrição` e roadmap em `docs/roadmap/`.

## O que muda em relação ao iShinyDex

- **Não há catálogo canônico.** No iShinyDex o centro é uma coleção fechada (os Pokémon). Aqui o volume vem dos registros do próprio usuário.
- **Sem backend.** Os dados de referência (métodos de preparo, processos como natural/lavado/honey, variedades, roda de sabores) são pequenos e cabem num JSON estático dentro do app. Resultado: **um repositório só**, sem submodules.

## Funcionalidades candidatas

1. **Estoque de grãos:** torrefação, origem, processo, variedade, data de torra e peso restante, com indicador de frescor ("descansando", "no auge", "passando do ponto") calculado pela data de torra.
2. **Diário de preparo:** método, dose, moagem, água, temperatura, tempo e nota, ligado ao grão usado.
3. **Equipamentos:** moedores, métodos e máquinas, guardando a regulagem do moedor por grão.
4. **Receitas com timer guiado,** por exemplo para V60: "despeje 50 g, espere 30 s, …".
5. **Calculadora de proporção** (1:15, 1:16…), de dose para água e de água para dose.
6. **Notas de degustação** com a roda de sabores e a comparação entre preparos do mesmo grão.

## Decisões (2026-11-28)

As perguntas em aberto foram respondidas assim:

| Pergunta | Resposta | O que muda |
| --- | --- | --- |
| Prática principal | **Espresso** | A tela que recebe mais atenção é a de registrar uma extração (dose, rendimento, tempo, regulagem). O modelo de preparo já nasce com um campo `method`, para o coado entrar depois sem migração dolorosa. |
| Dor principal | **Lembrar a receita que deu certo** | O escopo mínimo é grão + diário de extrações + "receita de referência" por grão. Estoque, timer, calculadora e degustação vão para o [backlog](roadmap/backlog.md). |
| Sync | **Depois** | A v0.1 é só local, mas os dados ficam num único JSON versionado (`schemaVersion`), pronto para o Dropbox. Para não perder dados nesse meio-tempo, a v0.1 traz exportar/importar backup. |
| Identidade visual | **Própria** | Tema novo em tons de café, mas com a mesma estrutura de tema do iShinyDex (cores como dado, claro e escuro). |

O plano da primeira versão está em [roadmap/v0.1.0.md](roadmap/v0.1.0.md).
