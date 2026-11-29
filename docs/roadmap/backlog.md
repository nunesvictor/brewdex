# Backlog (pool de ideias)

Tudo que queremos fazer e ainda não tem versão. Ao planejar uma versão, os itens escolhidos saem daqui e entram no plano `vX.Y.Z.md`. Cada item ganha uma issue na milestone **Backlog** quando o repositório tiver issues.

## Grãos e estoque
| Ideia | Notas |
| --- | --- |
| Peso restante do pacote | Descontar a dose de cada extração; avisar quando estiver acabando. |
| Indicador de frescor | "Descansando", "no auge", "passando do ponto" pela data de torra. No espresso, o descanso costuma ser maior que no coado: as faixas dependem do método. |
| Variedades como lista de referência | Na v0.1 é texto livre; virar lista quando houver dados para sugerir. |
| Esconder a variedade igual ao nome ([#23](https://github.com/nunesvictor/brewdex/issues/23)) | Nos varietais (Orfeu Catucaí, Japy), o nome do café é a variedade, e o detalhe do grão repete "Catucaí". Não mostrar a variedade quando for igual ao nome; o dado continua salvo. Visto no teste da v0.1.0. |

## Preparo
| Ideia | Notas |
| --- | --- |
| Coado (V60, Chemex, AeroPress) | O modelo já tem `method`; falta a tela com água, temperatura e etapas. |
| Receitas com timer guiado | "Despeje 50 g, espere 30 s, …". Faz mais sentido com o coado. |
| Calculadora de proporção | Dose → água e água → dose (1:15, 1:16…); no espresso, dose → rendimento. |
| Máquinas e cestos | Guardar a máquina e o cesto de cada extração. |
| Dica de dial-in | A partir do sabor (ácido/amargo) e do tempo, sugerir afinar ou engrossar a moagem. |

## Degustação
| Ideia | Notas |
| --- | --- |
| Notas com a roda de sabores | Roda como JSON de referência no app. |
| Comparar extrações do mesmo grão | Lado a lado, com o que mudou entre elas destacado. |

## Plataforma
| Ideia | Notas |
| --- | --- |
| Sync pelo Dropbox | Reaproveitar o `features/sync` do iShinyDex; o documento da v0.1 já é o formato. Forte candidata à v0.2. |
| Funcionar sem internet | Guardar o app no aparelho (service worker com cache por versão, como o `sw.js` do iShinyDex) para abrir offline. O esqueleto (#2) sai sem isso. |
| Lembrete de backup | Um aviso no app depois de N dias sem exportar (decidido na #10: na v0.1, só o texto fixo em Ajustes → Dados). Perde o sentido quando o sync chegar; baixa prioridade. |
| Modo de demonstração | Dados de exemplo em memória, como o `/demo/` do iShinyDex. |
| App nativo (iOS) | Como o `.ipa` do iShinyDex, depois que o web estiver estável. |
