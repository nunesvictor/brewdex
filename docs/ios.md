# App do iPhone (.ipa)

O BrewDex sai de dois jeitos. Os dois usam o mesmo código e os mesmos dados:

| | **Atalho do Pages (PWA)** | **App do iPhone (.ipa)** |
| --- | --- | --- |
| Como instala | Safari → Compartilhar → "Adicionar à Tela de Início" | Pela fonte do BrewDex no BariStore (ou o `.ipa` da release, com o iLoader) |
| Atualiza | Sozinho, ao abrir | Pelo BariStore, que avisa de versão nova |
| Validade | Sem validade | 7 dias com um Apple ID gratuito; renove pelo BariStore |
| Ícone | Escuro (fundo tinta) | Claro (fundo creme): dá para saber qual está aberto |

O PWA continua o principal: o `.ipa` é gerado em paralelo e, se falhar, o site sai igual. O esquema é o do iShinyDex (o `ipa.yml` e o ícone claro do frontend#471).

## Como o .ipa é gerado
- O workflow **Release** chama o **iOS (.ipa)** (`.github/workflows/ipa.yml`) logo depois de criar a release, em paralelo ao Pages. Nada sai no `dry_run`.
- O build roda numa máquina macOS do GitHub, porque compilar para iOS exige o Xcode. Usamos a `macos-15-intel`: no iShinyDex, a fila arm64 cancelou jobs por falta de máquina.
- O comando é `flutter build ios --release --no-codesign`, com a mesma `DROPBOX_APP_KEY` do Pages. A versão e o build vêm da tag: `v1.1.0` vira `1.1.0` (build `10100`).
- O `.ipa` é só um zip com o `Runner.app` dentro de uma pasta `Payload/`. Ele sai **sem assinatura**: quem assina é a ferramenta de instalação, com o seu Apple ID.
- O arquivo `brewdex-<tag>-ios.ipa` é anexado à release e também fica como artifact da execução por 30 dias.
- Para gerar de novo, à mão: GitHub → Actions → **iOS (.ipa)** → Run workflow, com a tag. Com o nome de um branch, sai só o artifact, para testar antes da release.

## Instalar pelo BariStore
O app não está na App Store. Ele é instalado por fora ("sideload"), assinado com o seu Apple ID, que pode ser gratuito. O caminho é o [BariStore](https://barismd.github.io/BariStore/): uma loja que roda no próprio iPhone, sem computador (#226).

1. **Instale o BariStore** pelo [site oficial](https://barismd.github.io/BariStore/), seguindo os passos de lá. Ele pede iOS 17.4 ou mais novo e roda dentro do a-Shell (um app da App Store), por isso não ocupa nenhuma vaga de app.
2. **Adicione a fonte do BrewDex:** no BariStore, em Opções → Sources, adicione

       https://raw.githubusercontent.com/nunesvictor/brewdex/altsource/altsource.json

3. **Instale o BrewDex** pela fonte.
4. **Na primeira vez, autorize o desenvolvedor** no iPhone: Ajustes → Geral → VPN e Gerenciamento de Dispositivos.

Com um Apple ID gratuito:
- **O app vale 7 dias.** Para não vencer, crie uma automação diária nos Atalhos do iOS com o "Refresh all" do BariStore, como o [guia de Atalhos do BariStore](https://github.com/barismd/BariStore/blob/main/docs/shortcut.md) explica: ela renova todos os apps sozinha, em segundos e sem mudar a versão. Testado em 2026-12-31: a renovação da meia-noite funcionou. Sem o Atalho, use o "Refresh all" na lista de apps do BariStore antes de vencer.
- **No máximo 3 apps** instalados por fora ficam ativos ao mesmo tempo. O BariStore não conta; o iShinyDex, sim.
- **Versão nova** aparece nas atualizações do BariStore, porque o app veio da fonte. Os dados ficam no aparelho e continuam na atualização.

### Sem o BariStore: o .ipa e o iLoader
1. Baixe o `brewdex-<tag>-ios.ipa` da [página de releases](https://github.com/nunesvictor/brewdex/releases).
2. Instale com o **iLoader**, no computador, com o iPhone conectado. É o mesmo caminho do iShinyDex.
3. Autorize o desenvolvedor, como no passo 4 acima.

Instalado assim, o app não recebe avisos de versão nova, e vale 7 dias; depois, reinstale pelo iLoader.

## A fonte do BariStore (#201)
O BariStore só avisa de versão nova para um app que veio de uma **fonte**. Instalado por link direto do `.ipa`, o app nunca aparece nas atualizações. A fonte do BrewDex é um JSON no formato AltSource, o do AltStore (o endereço está em "Instalar pelo BariStore").

Um app já instalado por fora passa para a fonte instalando o BrewDex por ela, por cima: o bundle id é o mesmo, então os dados ficam. Depois, permita de novo o desenvolvedor.

Testado no iPhone em 2026-12-29: a fonte entrou, o app foi instalado por ela e os dados continuaram.

Depois disso, cada release nova aparece nas atualizações.

Como a fonte é mantida:
- O `tool/altsource.py` monta o JSON. Ele guarda as 10 versões mais novas, da mais nova para a mais antiga, porque o BariStore lê só a primeira e a compara por semver.
- O workflow **iOS (.ipa)** roda o script depois de anexar o `.ipa` à release, e grava o resultado no branch `altsource`, fora da `main`. Assim, a fonte nunca aponta para um arquivo que ainda não existe.
- Se o `.ipa` de uma tag for gerado de novo, a entrada dela é trocada, sem ir para a frente da lista.

## Passar os dados do atalho para o app
Os dados ficam em cada um, separados:
1. No **atalho**, vá em Ajustes → Seus dados → Exportar backup.
2. No **app**, vá em Ajustes → Seus dados → Importar backup e escolha o arquivo.

Com o sync do Dropbox ligado nos dois, a junção é automática.

## O que muda no app
O que no PWA depende da página do Safari ganha um equivalente nativo no app (#193). A escolha é por `kIsWeb`:

| | PWA (`core/web/browser_web.dart`) | App (`core/platform/native.dart`) |
| --- | --- | --- |
| Exportar backup | Download do arquivo | Folha de compartilhar do iOS (`share_plus`): "Salvar em Arquivos", AirDrop… |
| Importar backup | Seletor da página | Seletor do app Arquivos (`file_picker`) |
| Tela acesa no cronômetro | Wake Lock da página | `wakelock_plus` |
| Som do guia | Web Audio | `audioplayers`, categoria "playback": toca até no silencioso |
| Login do Dropbox | Sai e volta para a página | Na janela de login do iOS (`flutter_web_auth_2`), que volta sozinha ao app (#214): o Dropbox volta para `web/oauth.html` no Pages, que repassa o código para `brewdex://oauth`. Se a janela for cancelada ou falhar, o plano B: o Dropbox mostra um código, que a pessoa cola no app (#193) |
| Avisos do cronômetro com o app no fundo | Não tocam (o Safari congela a página) | Notificações locais (`flutter_local_notifications`) agendadas no "Começar", com a colher como som; com o app aberto, só a colher do app (#204). Seguem a chave do silencioso |
| Preparo em andamento na tela bloqueada | Não há | Live Activity (extensão `ios/BrewTimer`, iOS 16.2+): o relógio e a barra andam sozinhos; o destaque da etapa muda quando o app está aberto (#205) |
| Voltar | Histórico do navegador | Gesto de voltar do iOS (a animação Cupertino do tema) |

O `native.dart` só chama os plugins, e fica fora da cobertura como o `browser_web.dart`. Quem escolhe entre os dois (`BackupFiles`, `Chime`, `screenKeeper`, `Browser`) recebe as funções por parâmetro e é testado com falsos.

## Ícones
O `tool/icon/generate_icons.py` gera os dois de uma vez:
- o escuro, para o Pages: `web/icons/`, `web/favicon.png`;
- o claro, para o app: `ios/Runner/Assets.xcassets/AppIcon.appiconset/`, nos tamanhos do `Contents.json`.

O ícone do app não tem canal alfa: a Apple recusa ícone com transparência.

## A Live Activity (#205)
O cronômetro do coado e da prensa aparece na tela bloqueada e na Dynamic Island enquanto corre.

- **A extensão.** `ios/BrewTimer` é uma extensão de widget (WidgetKit + ActivityKit), adicionada ao projeto pelo `tool/ios_add_brew_timer.rb`.
  - `ios/Runner/BrewTimerAttributes.swift` (nos dois alvos) diz o que ela recebe: o método, o período ideal, a hora do "Começar" e as etapas.
- **O canal.** O app fala com ela pelo canal `brewdex/live_activity` (no `AppDelegate.swift`), com `start`, `update` e `end`.
  - No Dart, o `LiveActivity` (`core/live_activity.dart`) faz as chamadas, que ficam no `core/platform/native.dart`.
  - Os textos saem do Dart, nas duas línguas.
- **Sem servidor de push.** O app só muda o conteúdo enquanto está aberto. O relógio (`Text(timerInterval:)`) e a barra (`ProgressView(timerInterval:)`) o iOS desenha sozinho. Por isso a atividade mostra todas as etapas com a hora.
- **O Parar salva direto (#232).** O cronômetro devolve o resultado sem a folha de salvar, e o formulário salva como "provar depois". O toque só é respondido ao iOS depois de salvar (no máximo 5 s), para o app não ser congelado no meio.
- **O lembrete de avaliar (#232).** Salvar para provar depois, pelo cronômetro, agenda uma notificação 5 minutos depois, com a rota da avaliação no `payload`. O `NotificationTaps` abre a rota no toque, também quando a notificação abre o app do zero. Avaliar cancela o lembrete. Os avisos do cronômetro usam os ids abaixo de 1000, e cancelá-los não apaga os lembretes.
- **Cabe em 160 pontos (#229).** É a altura máxima na tela bloqueada, e o iOS corta o resto. Por isso não há a lista das etapas: só a da vez e a próxima ("aos 4:00 · ④ …").
- **Os botões Recomeçar e Parar (#223, iOS 17+).** São `Button(intent:)` com o `BrewTimerIntent`, um `LiveActivityIntent` definido em `BrewTimerAttributes.swift`, nos dois alvos. O intent roda no processo do app, acordado no fundo; o `AppDelegate` repassa o toque ao Dart (`action` no canal `brewdex/live_activity`) e espera a resposta, para o iOS não congelar o app no meio. A hora do "Começar" fica no `ContentState`: o Recomeçar atualiza a mesma atividade, porque abrir uma nova com o app no fundo não vale. Se o app tinha sido fechado, ninguém atende, e a atividade fecha.
- **A barra por etapa (#216).** Uma barrinha por etapa, cada uma um `ProgressView(timerInterval:)` do começo ao fim da sua etapa. A largura segue a raiz quadrada da duração, e o "etapa N de M" vem traduzido do Dart.
- **Abrindo do zero,** o app fecha uma atividade que tenha sobrado.
- **A assinatura.** O `ipa.yml` assina o app e a extensão ad hoc com as entitlements (hoje vazias) antes de empacotar, e o BariStore assina de novo ao instalar. Testado no iPhone com a conta gratuita em 2026-12-29.
- **O App Group.** Um widget que leia dados do app precisaria de um App Group. O BariStore registra o grupo com outro nome e grava o nome real na chave `ALTAppGroups` do `Info.plist`, então o código tem que ler o nome dali. Ver nunesvictor/ishinydex#340.

## O login do Dropbox (#214)
O Dropbox só volta para um endereço HTTPS cadastrado no console. Por isso, no app do iPhone, o login volta para a `oauth.html` do PWA publicado (aqui, `https://nunesvictor.github.io/brewdex/oauth.html`), uma página pequena que só repassa o código para `brewdex://oauth`. A janela de login do iOS (`ASWebAuthenticationSession`, pelo `flutter_web_auth_2`) reconhece o `brewdex://`, fecha e devolve o código ao app, que conclui o login (PKCE) como no PWA.

- **Cadastro, uma vez:** no console do Dropbox (App Console → o app → Settings → OAuth 2 → Redirect URIs), acrescentar `https://nunesvictor.github.io/brewdex/oauth.html`, ao lado do endereço do PWA.
- **Sem endereço fixo:** o código não guarda o endereço do Pages (o `tool/build_pages.sh` recusa `github.io` em `lib/` e `web/`). O `ipa.yml` monta o endereço a partir do repositório e o passa com `--dart-define=APP_URL=...`. Sem ele, como no `flutter run`, o login vai direto pelo código.
- **Plano B:** sem o cadastro, ou com a janela cancelada, a tela de sync oferece o login pelo código colado (#193).
