# A regra dos campos

Desde a v1.0.1 ([#169](https://github.com/nunesvictor/brewdex/issues/169)), o controle de um campo depende do tipo do dado, e não da tela onde ele aparece. Campos parecidos têm sempre o mesmo controle. Um campo novo segue esta tabela; se nenhuma linha servir, a regra muda aqui antes.

| Dado | Controle | Exemplos |
|---|---|---|
| Número com unidade | Linha da receita (`RecipeRow`) que abre a folha do número (`showNumberSheet` + `NumberSheet`, em `lib/core/widgets/number_sheet.dart`): régua, − e +, campo para digitar | dose, rendimento, tempo, regulagem, temperatura, água, leite, tônica, peso do pacote, "Quanto saiu?" |
| Até 4 opções, que mudam a cada extração | Botões à vista | estilo, grupo da bebida (copos), filtro |
| Lista maior, ou que quase não muda | Linha que abre a folha de escolha (`pickChoice`, em `lib/core/widgets/pick_sheets.dart`), com uma frase por opção | bebida, qual leite, espuma, processo, torra |
| Texto curto | Linha que abre a folha de texto (`pickText`), com as sugestões de antes | origem, variedade |
| Texto longo | Campo direto na tela | comentário, notas |
| Data | Linha que abre o calendário | torra, abertura |
| Sim ou não | Chave | moído, sem lactose, arquivar o pacote anterior |

## A faixa recomendada

Onde existe uma faixa recomendada, ela aparece em dourado claro atrás da régua, com uma frase embaixo do número: "no alvo · 25–32 s", "mais curto que o alvo", "mais frio que o alvo". Fora da faixa, o texto fica apagado: não é erro, é informação. Não há cores de semáforo, porque o vermelho é do alerta e o verde não é da paleta.

| Campo | Faixa | Onde está a regra |
|---|---|---|
| Tempo | o alvo do estilo (espresso) ou do método (coado e prensa) | `targetSeconds` |
| Rendimento (espresso) | a proporção do estilo, com a dose escolhida | `espressoTargetRatio` |
| Água (coado e prensa) | um ponto em volta da proporção de partida (1:15–1:17 no coado, 1:14–1:16 na prensa) | `brewTargetRatio` |
| Temperatura | 90–96 °C no espresso; 92–96 °C no coado e na prensa | `targetTemperature` |
| Leite | a faixa da bebida, em ml ou em gramas | `milkRange` |
| Água e tônica da bebida | a faixa da bebida (60–100 ml no long black, 100–150 ml nas outras) | `waterRangeMl` |

Sem valor, a régua parte do começo da faixa; sem faixa, do zero (ou do valor de antes, quando existe).
