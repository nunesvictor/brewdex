# Roadmap

Um plano por versão, com o escopo, as issues e a ordem de execução. As mudanças acumulam na `main` e saem juntas na release da versão (tag `v*` com SemVer). O plano pode mudar até a implementação começar.

As ideias ainda sem versão ficam no [backlog](backlog.md), de onde escolhemos os itens de cada versão. A origem do projeto e as decisões iniciais estão em [../ideia.md](../ideia.md).

## Fluxo (combinado em 2026-11-28)
- **Aprovação antes de implementar.** Issues com tela ganham um **mock**; issues sem tela (infraestrutura, dados) ganham um **roteiro**, comentado na própria issue. A implementação só começa depois da aprovação do usuário, no chat ou nos comentários do canvas.
- **Mocks:** um canvas por versão, com uma página de índice (o status de cada item) e uma página por issue. O plano da versão e cada issue apontam para ele.
  - v0.1.0: https://claude.ai/artifact/6ym7VFjhzbCY7k2af48VCF
- **Execução:** issue → branch `<n>-<resumo>` → PR com `Closes #n` e título `tipo: descrição` → CI verde → **o Claude faz o squash merge** (autorizado pelo usuário) e segue para a próxima. Se a implementação precisar fugir do que foi aprovado, para e pergunta antes.
- **Release:** o plano da versão ganha a seção `## Notas da release` (o resumo e os avisos), que o `tool/release.py` põe no topo das notas da release do GitHub (#164). Confira no log do `dry_run`.
- **Ritmo:** enquanto um PR roda na CI, o Claude já prepara o roteiro ou o mock da próxima issue; implementar continua dependendo da aprovação.
- **Só o usuário:** aprovar a criação ou a mudança do ambiente de nuvem. O workflow Release usa o token do próprio Actions (decidido na #2), sem secret para cadastrar.

| Versão | Status | Plano |
| --- | --- | --- |
| v1.0.4 | lançada em 2026-12-27 (a colher na caneca a cada troca de etapa do guia); falta o teste no iPhone | [v1.0.4.md](v1.0.4.md) |
| v1.1.0 | lançada em 2026-12-28: o app do iPhone (.ipa em cada release, com o ícone claro) e os equivalentes nativos; falta o teste no iPhone | [v1.1.0.md](v1.1.0.md) |
| v1.1.1 | lançada em 2026-12-29: os avisos do coado e da prensa, com ou sem o guia | [v1.1.1.md](v1.1.1.md) |
| v1.2.0 | lançada em 2026-12-29: no app do iPhone, a Live Activity, os avisos como notificações e a colher de volta; a etapa atual embaixo do cronômetro; testada no iPhone | [v1.2.0.md](v1.2.0.md) |
| v1.3.0 | lançada em 2026-12-30: login do Dropbox no app do iPhone sem colar o código, e a barra da Live Activity dividida por etapa | [v1.3.0.md](v1.3.0.md) |
| v1.3.1 | lançada em 2026-12-30: botões Parar e Recomeçar na Live Activity | [v1.3.1.md](v1.3.1.md) |
| v1.3.2 | lançada em 2027-01-01: a Live Activity cabendo na tela bloqueada | [v1.3.2.md](v1.3.2.md) |
| v1.3.3 | lançada em 2027-01-02: o Parar da Live Activity salva direto, e um lembrete pede a avaliação | [v1.3.3.md](v1.3.3.md) |
| v1.0.3 | lançada em 2026-12-27 (o carimbo diz "curto" ou "longo" no lugar de "fora do estilo"); falta o teste no aparelho | [v1.0.3.md](v1.0.3.md) |
| v1.0.2 | lançada em 2026-12-25 (o botão flutuante encolhe na rolagem; a barra flutuante da `v1.0.2-beta.1` foi testada e revertida); falta o teste no aparelho | [v1.0.2.md](v1.0.2.md) |
| v1.0.1 | lançada em 2026-12-24 (ajustes do teste da v1.0 no aparelho: cartão do grão, régua dos números com a faixa do alvo, regra dos campos, ícone novo); falta o teste no aparelho | [v1.0.1.md](v1.0.1.md) |
| v1.0.0 | lançada em 2026-12-24 (visual novo "Cafeteria artesanal", ritual do preparo, prensa francesa, guia do método, formato 10); testada no aparelho (os ajustes saíram na v1.0.1) | [v1.0.0.md](v1.0.0.md) |
| v0.9.0 | lançada em 2026-12-22 (estilo do espresso e bebidas com água, formato 9); falta o teste no aparelho | [v0.9.0.md](v0.9.0.md) |
| v0.8.4 | lançada em 2026-12-15 (a origem que já está no nome não se repete no detalhe); falta o teste no aparelho | [v0.8.4.md](v0.8.4.md) |
| v0.8.3 | lançada em 2026-12-12 (o tipo do leite e o "sem lactose" na extração); falta o teste no aparelho | [v0.8.3.md](v0.8.3.md) |
| v0.8.2 | lançada em 2026-12-12 (notas novas na roda e leite sem lactose à parte, formato 8); falta o teste no aparelho | [v0.8.2.md](v0.8.2.md) |
| v0.8.1 | lançada em 2026-12-11 (variedade junto do nome e frescor do pacote fechado); falta o teste no aparelho | [v0.8.1.md](v0.8.1.md) |
| v0.8.0 | lançada em 2026-12-10 (torra do grão, dica de moagem pela torra e novo pacote de um café já cadastrado); falta o teste no aparelho | [v0.8.0.md](v0.8.0.md) |
| v0.7.0 | lançada em 2026-12-10 (bebidas com leite, cadastro de leites e comparar extrações); falta o teste no iPhone | [v0.7.0.md](v0.7.0.md) |
| v0.6.0 | lançada em 2026-12-09 (cartão enxuto, detalhe da extração e avaliação depois de tomar), testada no iPhone | [v0.6.0.md](v0.6.0.md) |
| v0.5.0 | lançada em 2026-12-05 (degustação: sabores, atributos, notas do pacote e dica de dial-in), testada no iPhone; patch v0.5.1 (pó de pacote no espresso) | [v0.5.0.md](v0.5.0.md) |
| v0.4.0 | lançada em 2026-12-02 (coado no suporte Melitta, referência por método, pó já moído), testada no iPhone; patches v0.4.1 (proporção nos dois sentidos) e v0.4.2 (splash) | [v0.4.0.md](v0.4.0.md) |
| v0.3.0 | lançada em 2026-12-01 (sync pelo Dropbox), testada no iPhone e no computador; patches v0.3.1 (navegação, texto de Dados, correções do sync, Pages) e v0.3.2 (gesto de voltar do iPhone) | [v0.3.0.md](v0.3.0.md) |
| v0.2.0 | lançada em 2026-12-01 (o grão e o dia a dia: data de abertura, frescor, peso restante, filtro, offline); teste no iPhone quando chegar um pacote novo | [v0.2.0.md](v0.2.0.md) |
| v0.1.0 | lançada em 2026-11-29 (espresso: grãos, diário de extrações, receita de referência e backup), confirmada no iPhone; patches v0.1.1 (topo do app no iPhone) e v0.1.2 (aviso com Desfazer) no mesmo dia | [v0.1.0.md](v0.1.0.md) |
