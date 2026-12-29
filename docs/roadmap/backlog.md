# Backlog (pool de ideias)

Tudo que queremos fazer e ainda não tem versão. Ao planejar uma versão, os itens escolhidos saem daqui e entram no plano `vX.Y.Z.md`. Cada item ganha uma issue na milestone **Backlog** quando o repositório tiver issues.

## Grãos e estoque
| Ideia | Notas |
| --- | --- |
| Variedades como lista de referência | Na v0.1 é texto livre; virar lista quando houver dados para sugerir. |

## Preparo
| Ideia | Notas |
| --- | --- |
| Outros métodos de coado (V60, Chemex, AeroPress, prensa) | O coado no suporte Melitta entrou na v0.4.0; os outros, quando o usuário tiver. |
| Receitas com timer guiado | "Despeje 50 g, espere 30 s, …". Faz mais sentido com o coado. |
| Calculadora de proporção | A sugestão de água no coado (1:16) entrou na v0.4.0; falta a calculadora à parte (água → dose, outras proporções, espresso). |
| Máquinas | Cadastro de máquinas, para quem tem mais de uma. O filtro (cesto) da extração entrou na v0.2.0; a máquina volta quando houver uma segunda. |

## Degustação
| Ideia | Notas |
| --- | --- |

## Plataforma
| Ideia | Notas |
| --- | --- |
| Juntar ao importar um backup | Hoje importar substitui. A junção da v0.3.0 (#43) já faz o trabalho; falta a escolha na tela, como no iShinyDex. |
| Lembrete de backup | Um aviso no app depois de N dias sem exportar (decidido na #10: na v0.1, só o texto fixo em Ajustes → Dados). Perde o sentido com o sync da v0.3.0; baixa prioridade. |
| Modo de demonstração | Dados de exemplo em memória, como o `/demo/` do iShinyDex. |
| Revisão da interface (v1.0?) | Pedida em 2026-12-10: depois que as funcionalidades estiverem prontas. Trocar os botões de alternância (SegmentedButton), que ficam feios e já deixaram o texto estourar o widget, e rever as telas em geral. |
| Qual leite fica melhor | Com o cadastro de leites (v0.7), cruzar leite × bebida × nota. |
| Aba "Extrações" | Sugerida no mock da barra flutuante (v1.0.2): o histórico de todas as extrações, de todos os grãos, como terceira aba da pílula. A barra flutuante foi revertida depois do teste; a aba só faz sentido com uma nova abordagem para a navegação. |

## App do iPhone
Do levantamento de 2026-12-29, feito depois que o app passou a ser instalado e atualizado pelo BariStore. As notificações locais (#204) e a Live Activity (#205) já têm issue.

| Ideia | Notas |
| --- | --- |
| Ações rápidas no ícone | `quick_actions`: "Nova extração" com o último grão, no toque longo no ícone. Barato, só Flutter. |
| Widget | "Quanto resta do pacote" ou "último café", na tela de início e na bloqueada (`home_widget` + WidgetKit + App Group). Depende do teste do App Group no BariStore (#205). |
| Login do Dropbox voltando ao app | Um esquema de URL próprio (`brewdex://`) no lugar de colar o código (#193). Precisa cadastrar o endereço de volta no console do Dropbox. |
| Atalhos da Siri e Botão de Ação | App Intents em Swift: "Começar uma prensa" sem abrir o app. Ganho pequeno no BrewDex. |
| Backup pelo "Abrir com" e pasta no Arquivos | Abrir o `.json` do backup direto no app e deixar a pasta do app visível no Arquivos. Pequeno. |

Não recomendados: sync em segundo plano (o iOS não garante quando roda), app do Apple Watch (difícil de instalar por fora) e qualquer coisa que dependa de push de servidor (fora da conta gratuita).
