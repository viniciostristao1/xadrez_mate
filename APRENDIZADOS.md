# APRENDIZADOS — notas técnicas e gotchas do Mateflow

## 2026-12-21 — Documentação do Equation HL reunida

- Faltavam: v0.41.1–v0.46.0 no `AGENTS.md` §7, o jogo no mapa do §8 (e o Go), Equation HL/Go no README e nas IDEIAS, e as decisões de regra/tela só existiam na conversa. Agora tudo está em `docs/equation-hl.md` (mapa, regras x adaptações, pedidos do dono, gotchas, pendências). **Ao mexer no jogo, atualize esse arquivo no mesmo commit de docs.**

## 2026-12-21 — v0.46.0 Rascunho: texto no motor, folha na tela

- `engine/equacao_rascunho.dart` só gera as linhas (testado contra a divisão e `sqrt` reais, 0 a 10); `widgets/equacao_rascunho.dart` desenha a folha. O relógio pausa por `_pausado` no `Timer` (não cancela). Pendente (2ª versão, dono pediu): √√ (duas raízes no mesmo número).

## 2026-12-21 — v0.45.0 Carta de baralho: naipe desenhado, nunca de ponta-cabeça

- O naipe é desenhado com `CustomPainter` (não depende de fonte). Pino no canto + pino no centro se tocavam (Preto virava um "L"): o canto leva só o valor. Dono não quer número de ponta-cabeça: o canto de baixo fica em pé.

## 2026-12-21 — v0.44.2 Montador por aba: estado precisa de GlobalKey

- As abas Conta do 1/20 são dois `MontadorConta` num `IndexedStack`; trocar de aba não levava as cartas. Agora `_trocarAba` copia (`copiarDe`) para a aba de destino se ela estiver vazia. As chaves são `GlobalKey` renovadas por rodada (a `ValueKey` antiga zerava o montador a cada rodada).

## 2026-12-20 — v0.44.1 Lados diferentes não são "empate"

- Baixo e Alto não se comparam: saldo 0 por pote dividido é "cada um ganhou o seu lado", nunca "empatada". O dono estranhou.

## 2026-12-20 — v0.44.0 Equation HL: feedback do resultado

- "Rodada" = uma mão inteira (6 etapas). Resultado = fichas: `saldoDaRodada` e `historico` na `Partida`; `vencedorDoLado` guarda quem venceu Baixo/Alto. O dono não percebia quem ganhou: resultado precisa de aviso grande, não linha de texto.

## 2026-12-20 — v0.43.1 Equation HL sem rolagem

- `CartasNaMesa` põe números e operadores numa linha com FittedBox (encolhe só se faltar largura). Meta do dono: a mão toda visível sem rolar.

## 2026-12-20 — v0.43.0 Equation HL: visual de jogo

- Mesa, placas, fichas e pote em `widgets/equacao_mesa.dart` (usados na partida e no Tutorial).
- O dono repara em sobra de linha no texto: no Tutorial, frase centralizada e linhas com "• " viram itens.

## 2026-12-20 — v0.42.0 Equation HL: leitura no celular

- O dono achou as cartas pequenas. Mesa usa `CartasNaMesa` (56/44 de largura, quebra em duas linhas).

## 2026-12-20 — v0.41.1 Regras da série x adaptações

- Regra criada por nós vai na seção "Adaptações deste app" do `equacao_regras.md`, nunca como regra da série.

## 2026-12-20 — v0.41.0 Equation HL: revisão do dono

- O dono quer o mais parecido possível com a série e revisa as regras com o ChatGPT. Aplicada a 2ª revisão dele.
- A alternância de quem começa vem desse documento; não foi confirmada em outra fonte (namu.wiki responde 403).

## 2026-12-20 — v0.40.0 Equation HL com as regras do programa

- Regulamento único em `app/assets/equacao_regras.md` (o app mostra esse arquivo). Mudou regra → mudar lá, no motor, nas lições e no tutorial `equacao_mao_screen.dart` (há teste dos números do tutorial).
- A v0.39.0 errou a ordem (aposta final antes das contas), deixava recusar o × e pôr duas √ no mesmo número. Conferido com transcrição do episódio e devilstable.app.

## 2026-12-20 — v0.39.0 Equation HL

- Regras só em `engine/equacao.dart` (cartas, conta, pote) e `engine/equacao_partida.dart` (fichas, apostas, rival). O rival não lê a fechada do jogador.
- Fontes: série *The Devil's Plan* (Wikipedia e Dexerto, regras parciais) e math-poker.com/rules; fotos do dono confirmam 0–10 e a precedência. Escolhas nossas: 20 fichas, entrada 1, baralho novo a cada rodada. (Superado depois: aumentos de qualquer valor e relógio de 90 s, ver v0.40/v0.41 e `docs/equation-hl.md`.)
- Não há partida salva: sair da mesa perde as fichas.
- Três logos em 360 px: espaço de 18 (28 estourava 4 px).
- Prévia das telas: `flutter test test/equacao_telas_test.dart --dart-define=PREVIA=<pasta> --dart-define=FONTES=/root/flutter/bin/cache/artifacts/material_fonts`.

## 2026-12-13 — v0.38.2

- `CartaoTurno`: padding vertical 7, fonte 18, bolinha 28 (a caixa estava alta demais).

## 2026-12-13 — v0.38.1

- `CartaoTurno` virou Column: legenda (fina) → caixa (título + peça) → barrinhas + "lance N de M". Só a caixa tem borda/fundo.

## 2026-12-13 — v0.38.0 (cabeçalho em cartão único)

- `widgets/cartao_turno.dart` (`CartaoTurno`) substitui os `_HeaderBar` de `puzzle_screen` e `tatica_screen`. A legenda "Problema N" NÃO é maiúscula de propósito: `app_bootstrap_test` procura o texto `Problema `. Opção A escolhida na galeria (B–F descartadas).

## 2026-12-12 — v0.37.1 (tipografia do cabeçalho)

- AppBar do problema/tática em `FontWeight.w800`; o subtítulo "Problema N · nível" em `w300`. Os 6 layouts de cabeçalho (galeria A–F) seguem em aberto: o usuário ainda não escolheu.

## 2026-12-12 — v0.37.0 (Go: retomar partida)

- `services/go_partida_service.dart` guarda a partida de Go como LISTA DE LANCES (`[x,y]`/`null`=passe) em `go_partida_salva`; `GoJogoScreen(retomar:)` refaz os lances no motor. Partida vazia/encerrada apaga. Escolhas: `go_ultimo_nivel/tamanho/cor`.
- `GoHomeScreen`: jogar livre passo 1 = início (Retomar/Nova/botões/2P), passo 2 = tabuleiro do 2P. Caixa de confirmação vem ANTES do `escolher(...)` (senão o cartão fica travado após Cancelar). `BotaoAjuste` virou widget compartilhado (`widgets/botao_ajuste.dart`).

## 2026-12-12 — v0.36.0 (retomar partida)

- **Persistência:** `services/partida_service.dart` guarda UMA partida em `shared_preferences` (JSON em `jogo_partida_salva`) e as últimas escolhas (`jogo_ultimo_nivel`, `jogo_ultima_cor`). Toda falha é engolida. `JogoScreenState._persistir()` salva (ou apaga, se acabou/sem lances) em `_checkEnd`, voltar/refazer, pausa e `dispose` (cronômetro); só vale para a posição inicial padrão (testes com FEN própria não gravam). `_restaurar` recarrega FEN, SANs, notas, snapshots, último lance e tempo; se for a vez do rival, ele responde.
- **Não persiste:** a pilha do "Refazer lance" e a dica ativa.
- **Tela Jogar:** o passo 0 virou o início (Retomar / Nova / botões Nível e Jogar de / Dois jogadores); o passo 1 só existe no 2P. Os callbacks `onStart*` agora são `FutureOr` e a tela espera a partida fechar para reler a salva (`main.dart` devolve o `Future` do `push`).
- **Testes:** `jogar_perguntas_test.dart` foi reescrito; em `jogo_test.dart` entraram salvar/retomar/apagar.

## 2026-12-12 — v0.35.1

- O brilho de uma passada (`_BrilhoUmaVez` em `CartaoOpcao`, v0.34.0) foi removido a pedido do dono. Não reintroduzir efeito de brilho/shimmer nos cartões de opção.

## 2026-12-12 — v0.35.0 (refazer, dica, seleção azul)

- **Refazer:** `_voltarLance` empilha um `_Refazer` (snapshot, FEN depois, SANs e notas desfeitos, último lance, fim) antes de restaurar. `_refazerLance` reaplica; se a vez ficou do rival, chama `_rivalMove`. `_userPlay` e `_resetState` limpam a pilha.
- **Dica:** `MiniEngine.chooseMove(level: niveisDoRival)` (Mestre, margem 0 = determinístico) alimenta `hintFrom/hintTo` do `ChessBoard` (seta + casas âmbar). Não altera a nota de precisão. Só fora do 2P.
- **Cor:** `select` = `0xFF3D8BFF` em todas as paletas e no tabuleiro Lichess (também vale para o contorno de liberdades do Go). Cinco botões redondos (54 px) cabem em 360×640.

## 2026-12-11 — v0.34.0 (animações)

- **Board muda no lugar:** o pai faz `_board.makeMove` no mesmo objeto, então o `ChessBoard` (agora `StatefulWidget`) guarda uma **foto** das 64 casas e compara no `didUpdateWidget`. Casas que apareceram ↔ vagaram com a mesma peça viram deslize (`lastFrom/lastTo` desempatam e cobrem promoção); peça que sumiu vira "fantasma" (captura/en passant). Mais de 6 casas mudando (problema novo) = sem animação. Desfazer anima ao contrário pelo mesmo caminho.
- **Sem animação infinita:** `pumpAndSettle` dos testes trava com `repeat()` sem fim. O pulso do xeque usa `repeat(count: 6)`; o brilho dos cartões e o confete são de uma passada só.
- **Efeitos:** `FeedbackService` (haptic sempre, som opcional, prefs `vibracao_ligada`/`som_ligada`); som via `audioplayers` ligado em `main.dart` (`tocarSom`), WAVs sintetizados em `assets/sons/`. Nos testes o gancho é nulo e `ChessBoard(feedback: false)` evita o canal.
- **Rotas:** `rotaSuave` (`widgets/rota_suave.dart`) substituiu todos os `MaterialPageRoute`.
- **Não feito (de propósito):** o "racha" (sequência) não existe no app, então não há contador para animar; as listas de problemas já entram escalonadas pelas perguntas animadas; `Hero` do logo não foi usado. Os sons não foram ouvidos num aparelho (só o CI compilou).

## 2026-12-08 — v0.33.0 (Aberturas sem Fundamentos)

- **Tela de entrada com uma opção:** ao tirar Fundamentos, a pergunta "O que você quer estudar?" ficaria com um cartão só. Removida; o passo 0 agora é o tipo (`_perguntaTipo`), e `ProgressoPerguntas` tem `total: 2`. Os `irPara` das respostas caíram de 2→1 e 1→0 (conferir ao mexer no fluxo de perguntas).
- **Testes:** o grupo "Aberturas" em `perguntas_temas_test.dart` começa direto no tipo. O `opcaoAberturas()` (que procurava o cartão "Aberturas") saiu junto. `S.perguntaEstudarAbertura` continua no `i18n.dart`, sem uso.

## 2026-12-07 — v0.32.0 (aberturas sem rolagem; Fundamentos paginado)

- **Por que rolava:** a lição era um `SingleChildScrollView` com o tabuleiro em `AspectRatio` de largura total. Em "Tabiya" o Próximo ficava abaixo da dobra. Também havia etapas juntadas (`oQueE` pulava 3, `armadilhas` pulava 2): "O que é?" somava três textos e passava de 800 px em 360 px de largura.
- **Layout sem rolagem:** o conteúdo da etapa é uma `Column` natural; o tabuleiro é o **único** filho `Expanded` (com um `LayoutBuilder` que faz `min(largura, altura)`). Só um filho flexível recebe o espaço que sobra. Com dois flexíveis (texto e tabuleiro), o `RenderFlex` divide a folga ao meio e não redistribui a parte que o texto não usou.
- **Teste de altura:** `aberturas_layout_test.dart` anda por todas as etapas de todas as aberturas com conteúdo, em 360×680, e confere que o botão de avançar fica dentro da tela e que não há `Scrollable`. Overflow vira exceção no teste. Em 360×640 a Tabiya com opções de três linhas estoura 12 px: por isso a altura mínima suportada é 680 (o celular de referência tem ~915 dp).
- **Troca animada:** `TrocaDePergunta(chave: stepIndex)` em volta do conteúdo (texto + tabuleiro). Os botões ficam fora da animação.
- **Fundamentos:** `AberturasFundamentosScreen` virou `StatefulWidget` com 6 páginas, contador na barra e Voltar/Próximo. Na última página o botão é "Concluído ✓" e fecha a tela. Cuidado no teste: o toque em "Concluído ✓" fecha a rota; o último toque do laço não pode vir antes da última checagem.
- **Removido:** a linha "Board atual: FEN" da etapa de jogar (texto de depuração).

## 2026-12-07 — v0.31.0 (cartões da home animados; voltar do Go)

- **Causa do "ao contrário":** o `GoHomeScreen(aprender: true)` abre direto no passo 1 (lições). O voltar chamava `voltarPasso()`, que foi para o passo 0 (pergunta de modo, com `OpcaoGrande` e a ordem antiga). Com `_aprender`/`_contraRival` ainda preenchidos, a barra de progresso também mostrava o total errado (5 bolinhas). Conserto: `_voltaAoMenu` (`aprender != null && passo == 1`) faz `Navigator.pop` na 1ª tela; `PopScope(canPop:)` usa a mesma condição. O passo 0 continua no código, mas nenhum atalho leva a ele.
- **Cartões da home = `OpcaoGrande`:** o `_BigButton` foi removido. A home usa o `PerguntasComPulso` (mixin) para o pulso; `escolher(i, depois)` chama a tela e depois zera `escolhido` (senão o próximo toque é ignorado, porque `escolher` retorna cedo se já há escolha).
- **Reentrada da animação:** `KeyedSubtree(key: ValueKey(_go))` em volta da coluna de cartões. Trocar de logo muda a chave e refaz o `ApareceEscalonado`; tocar no logo já selecionado não reanima.
- **Testes:** `find.byType(OpcaoGrande)` substitui `find.byType(Card)`. O guarda 360×640 agora verifica que o 5º cartão **rola** até a tela (`ensureVisible`), porque o tamanho novo não cabe sem rolagem. Teste de pulso: toca, espera `pumpAndSettle`, confere `AnimatedOpacity` = 1 e toca de novo (prova que o `escolhido` foi zerado).

## 2026-12-07 — v0.30.0 (níveis do rival no Go; 3 lições de táticas)

- **Rival por níveis** (`engine/go_ia.dart`): nível 1 é o rival antigo (inalterado). Níveis 2 e 3 simulam cada lance permitido com `jogar` → `pontuacao()` → `desfazer()` e escolhem o de maior vantagem na contagem (um lance à frente). O nível 2 escolhe às vezes entre os 3 melhores (30%). Custo medido em debug: 19×19, pior lance 200 ms, média 60 ms.
- **Simular e desfazer:** `desfazer` restaura células, vez, passes e capturas pela foto, então dá para testar lances sem copiar a partida. Empates saem com `candidatos.shuffle(_rnd)` (o `Random` não tem `shuffle`).
- **Fluxo:** "Com quem" → (se rival) "Nível" → "Tamanho" → "Cor". Os passos mudam conforme o caminho; `_total` = 5 com rival, 3 em dois jogadores. A ficha de tamanho só aparece depois de respondido (`passo >= 4` com rival).
- **Táticas** (`data/go_licoes.dart`, ids `fugir`, `ligar`, `ataque_duplo`): as afirmações (liberdades antes/depois) estão em `test/go_licoes_test.dart`. Se mudar uma posição, a conta de liberdades do teste cai junto.
- **Teste de caminho completo:** o teste da home percorre Jogar livre → Contra o rival → Avançado → 9×9 → Pretas, para pegar uma ordem de passos errada.

## 2026-12-07 — v0.29.4 (cartão Go em ordem, botões da partida só com ícone)

- **Botões só com ícone:** `Tooltip(message: ...)` envolve cada botão. A dica aparece ao segurar e vira o rótulo para leitor de tela. Testes localizam pelo `find.byTooltip` (não há mais texto). Atenção ao finder: o botão fica **dentro** do `Tooltip`, então para achá-lo a partir do tooltip use `find.descendant`, não `find.ancestor` (o erro veio como `Bad state: No element`).
- **Linha única:** os três botões estão no `BotoesGo` (Wrap). Teste `partida: Passar, Desfazer e Nova partida numa linha` compara a coordenada `dy` dos três. Largura mínima 64 px nos compactos para ficarem iguais.

## 2026-12-07 — v0.29.3 (botões do Go de fato menores; a v0.29.2 não mudou nada)

- **Erro da v0.29.2:** publiquei dizendo que os botões tinham diminuído sem medir. Medido depois com `tester.getSize` do `ButtonStyleButton`: todos os botões seguiam em **48 px**, inclusive na lição.
- **Causa 1 (confirmada):** `tema.filledButtonTheme.style.merge(compacto)` **não** sobrescreve o `minimumSize` do tema. Num teste isolado, o estilo mesclado segue em 48 px, enquanto o mesmo estilo passado direto no botão dá 36 px. Por isso `BotoesGo` agora monta o estilo completo com `FilledButton.styleFrom`/`OutlinedButton.styleFrom` (mesmas cores do `AppTheme`), e não mais um merge.
- **Causa 2:** o `tapTargetSize` padrão (`padded`) mantém a área de toque de 48 px. Nos botões compactos usa-se `MaterialTapTargetSize.shrinkWrap`, para que a altura medida seja a do botão visível.
- **Alturas** (`BotoesGo(altura:)`): lições 36 px; partida 9×9 42 px; 13×13 e 19×19 `null` (tema, 48 px, como estavam).
- **Regra de medição:** para tamanho de componente, meça com `tester.getSize` antes de dizer que mudou. Uma prévia PNG a olho não bastava (a da v0.29.2 parecia igual e eu não comparei com a medida).

## 2026-12-07 — v0.29.2 (botões compactos no Go; tabuleiro revertido)

- **Engano meu na v0.29.1:** o pedido era sobre os **botões** grandes, e eu mexi no **tabuleiro** (`GoTabuleiro`). Revertido para `0f639a5`. Antes de mudar um elemento, confirme qual é (um print com a área marcada evita isso).
- **Botões:** `app_theme.dart` define `minimumSize` 48 e fonte 16 para todos os botões (inclusive o xadrez). Não mexi no tema. Em vez disso, `widgets/go_botoes.dart` (`BotoesGo`) envolve a linha de botões em um `Theme` que faz `tema.filledButtonTheme.style.merge(compacto)` (altura 36, fonte 13, raio 12). `ButtonStyle.merge` mantém as cores do tema (a `FilledButton` continua âmbar).
- **Ícone de seta:** o botão "Passo anterior" tem `styleFrom(minimumSize: Size(44, 36))`; esse `styleFrom` local vence o do `BotoesGo`.
- **Prévia:** PNG de 360 px com o teste temporário (`toImage` após `runAsync`), lido com Read e depois apagado.

## 2026-12-07 — v0.29.1 (tabuleiros 5×5 e 9×9 com as casas do 13×13)

- **Causa:** `GoTabuleiro` ocupava sempre a largura toda (`AspectRatio(1)` + lado = `shortestSide`). Um 9×9 esticava as casas (passo ~91 px num 400 px de largura, contra ~63 px no 13×13); o 5×5 das lições ficava com casas de ~165 px.
- **Correção** (`widgets/go_tabuleiro.dart`): `lado = largura × min(1, n / _tamanhoReferencia)` com `_tamanhoReferencia = 13`, e o desenho fica `Center` + `SizedBox.square` dentro do `AspectRatio`, com o `GestureDetector` do mesmo tamanho (o toque continua mapeado no lado do desenho). 13×13 e 19×19 ficam como antes.
- **GOTCHA de teste:** `find.byType(GoTabuleiro)` agora pega o widget inteiro (largura toda). Para medir o tabuleiro use `find.descendant(of: find.byType(GoTabuleiro), matching: find.byType(CustomPaint))`.
- **GOTCHA de teste (2):** trocar `GoJogoScreen(tamanho: 13)` por `tamanho: 9` no mesmo `pumpWidget` **não** recria a partida: o `State` é reaproveitado e continua 13×13. Dê `key: ValueKey(n)` ao widget. O teste "tabuleiro 9×9 é menor que o 13×13" falhou exatamente assim até receber a chave.
- **Sessões de background:** `cmd &` dentro de `bash -c` sem `setsid` morreu quando o shell voltou (o `flutter test` sumiu no meio, sem linha `EXIT=`). Para suíte longa, use `setsid nohup ... &` e espere pelo `EXIT=` no log.

## 2026-12-07 — v0.29.0 (logos como seletor, placar fixo, "Anterior" na lição)

- **Seletor = dois logos clicáveis** (`_ModoLogo` em `screens/home_screen.dart`): `InkWell` + `Semantics(button, selected)`; o selecionado tem borda âmbar e `AnimatedOpacity` 1, o outro 0,45. Logo do Go em `assets/icon/go_logo.jpg` (arte 1296×1214 reduzida para 640 px, ~77 KB; declarada no `pubspec`). Não usa `SegmentedButton` mais.
- **GOTCHA de prévia PNG com imagem:** a imagem do `Image.asset` só decodifica em tempo real. Sem esperar, a prévia mostra caixa preta no lugar do logo (parecia bug, não era). Antes de `toImage`, use `tester.runAsync(() => Future.delayed(800 ms))` e um `pump`.
- **Placar fixo, botões acima:** o painel de pontuação ficou sempre visível e alonga a tela; por isso ele vem **depois** dos botões (`Passar`/`Desfazer`/`Nova partida` logo abaixo do tabuleiro). Em teste com botão embaixo da dobra (400×900), `tester.tap` erra sem falhar: use `tester.ensureVisible(...)` antes.
- **"Anterior" na lição** (`go_tutorial_screen.dart`): não há snapshot do tabuleiro. Guardamos `_lances` (passo + ponto de cada lance do aluno). Voltar = `novaPartida()` + reproduzir só os lances de passos anteriores + descartar os do passo revisto. Assim o ko continua correto (depende da ordem). O botão é só a seta (`Tooltip('Passo anterior')`), para caber na mesma linha dos outros.

## 2026-12-07 — v0.28.0 (Go: 11 lições, contagem, seletor na home)

- **GOTCHA de geometria do tabuleiro:** a margem era 5% do lado, mas a pedra tem raio 0,46 do espaçamento. Pedras nas bordas (x=0 ou x=n-1) saíam da madeira e eram cortadas pelo widget. Corrigido com `passo = lado / n` e `margem = passo / 2` (`_Geo` em `widgets/go_tabuleiro.dart`). **Quem calcula posição de ponto na tela (ex.: `pontoNaTela` nos testes) tem que usar a mesma fórmula**: o helper foi atualizado. O bug não aparecia nas lições antigas porque nenhuma tinha pedra na borda; a lição **Olhos** tem, e foi assim que apareceu na prévia PNG.
- **Contagem durante a partida** (`go_jogo_screen.dart`): `pontuacao()` é cheap, então o botão **Contagem** só liga/desliga `_mostrarContagem` e recalcula no `build`. O mesmo cartão (`_cartaoContagem`) serve para o provisório (texto "Na frente…/Vantagem…") e para o final ("Vencem…/Vitória por…"). O território do board segue o cartão (`placar?.territorio`).
- **Teste de tela com cartão aberto:** com o cartão de contagem visível, o botão de baixo sai da área de 600 px do teste; `tester.tap` nesse caso não acerta e o teste falha em `findsNothing`. Use `tester.ensureVisible(...)` antes de tocar no botão.
- **Seletor Xadrez | Go** (`screens/home_screen.dart`): `HomeScreen` virou `StatefulWidget` com `_go`; o seletor é um `SegmentedButton` numa `Row` com o logo, então não ocupa linha extra e a guarda de 360×640 continua valendo. Sem ícones nos segmentos (cabe em telas de 320 px). Os atalhos Go chamam `GoHomeScreen(aprender: true|false)`, que pula a 1ª pergunta (`passo = 1` no `initState`).
- **Lições de Go:** `licoesGo` tem 11 lições e `_icones` em `go_home_screen.dart` é **por posição** (um ícone por lição, na mesma ordem). Ao inserir lição no meio, reordene os ícones junto. `test/go_telas_test.dart` checa o título pelo número ("11. Quem ganha").
- **Prévia PNG** (técnica usada): teste temporário com `RepaintBoundary` + `renderObject<RenderRepaintBoundary>().toImage()` + `File.writeAsBytesSync`, lido com a ferramenta Read. Texto aparece como □ (fonte do teste), mas layout, geometria e cores ficam verificáveis. Apagar o teste depois.

## 2026-12-07 — v0.27.0 (Go: motor, tutorial animado, partida livre)

- **Motor do Go** em `engine/go.dart` (puro Dart, sem Flutter; regras só ali, como o xadrez). Captura é avaliada **antes** do suicídio (por isso `capturaria` e o suicídio com captura são legais). `_tentar(x,y,cor)` simula num copiado e devolve `MotivoGo` ou o tabuleiro resultante; `jogar` só aplica o que `_tentar` aprovou.
- **Ko** = "o novo tabuleiro é igual ao de dois lances atrás" (`_tabuleiros[len-2]`). Cobre a recaptura imediata de uma pedra e não precisa de regra especial. Passe também entra na lista (um passe não repete posição, então a regra continua correta). `desfazer` restaura células, vez, passes e capturas a partir de `_Foto`.
- **Pontuação por área** (`pontuacao()`): regiões vazias cercadas por **uma** cor viram território; tocadas pelas duas, são neutras. Komi 6,5. `PlacarGo.territorio` alimenta o desenho do território.
- **Rival simples** (`engine/go_ia.dart`): captura (85%), não enche o próprio olho (`olhoDe`), joga perto das pedras, passa se não há lance útil ou se o humano passou e ele já vence. Não é um motor forte: é para o aluno ganhar às vezes.
- **Lições** (`data/go_licoes.dart`): cada passo é `PassoGo(texto, acao, alvo, liberdadesDe)`; `acao` = `ver` | `jogar` | `qualquerPermitido` | `tentarProibido`. `test/go_licoes_test.dart` percorre **todas** as lições pelo motor: `jogar` precisa ser permitido, `tentarProibido` precisa ser proibido. Lição de ko: a recaptura do passo 3 é ko por construção (pretas (1,0),(0,1),(1,2); brancas (1,1),(2,0),(3,1),(2,2)).
- **Tabuleiro** (`widgets/go_tabuleiro.dart`): `CustomPainter` com 3 `AnimationController` **sem `repeat`** (entrada 360 ms, erro 420 ms, dica 900 ms), para o `pumpAndSettle` concluir nos testes. A pedra que cai é desenhada à parte (escala `easeOutBack`); as capturadas somem com `1 - entrada.value`. Toque = cruzamento mais próximo (aceita toque na folga da borda; fora da grade, nada).
- **GOTCHA de gradiente:** com `Paint.shader` a `color` do `Paint` **não** modula o desenho; o fade da pedra entra na alpha das cores do `RadialGradient`.
- **GOTCHA de Dart 3:** `switch` de comando não pode "cair" de um `case` não vazio para o seguinte (erro de compilação). Use `break;` em cada caso (ou `switch` expression).
- **GOTCHA de `late final` / closures:** não atribua um `late final` dentro de `setState(() {...})`; calcule o valor antes e depois use no closure.
- **Desfazer contra o rival:** desfazer só os lances do rival deixaria o humano sem lance para refazer (e o rival jogaria a abertura de novo). A regra é: desfazer até tirar **um lance do humano**; o botão fica desligado se ele não existe (`_podeDesfazer`).
- **Textos do Go só em pt-BR** (como a tela Aberturas): não entraram em `S` (pt/en/es). Se o app for traduzido, esta é a primeira leva a migrar.
- **Preview visual:** o teste temporário de `PNG` (ver a memória de preview headless) mostrou que a dica das liberdades e a pedra que cai estavam certas; texto aparece como □ no teste (artefato, não bug).

## 2026-12-04 — v0.26.0 (5 níveis do rival + conserto do sorteio)

- **Níveis** (`MiniEngine.chooseMove(level 1..5)`, `niveisDoRival = 5`): 1 **Monkey** = lance aleatório SEM captura (inclui en passant; só captura se TODO lance legal captura, p. ex. xeque forçado); 2 **Amador** (prof. 1, 30% lance qualquer, margem 150 cp — o antigo Fácil); 3 **Iniciante** (prof. 2, 10% qualquer, margem 120); 4 **Intermediário** (prof. 2, margem 60 — o antigo Médio); 5 **Mestre** (prof. 3, só o melhor — o antigo Difícil). Tabela `_niveis` + `_monkey`. Padrão de `chooseMove` agora é 4. Só o modo Jogar tem os 5; Mates/Tática/Defesa continuam Fácil/Médio/Difícil (`S.facil/medio/dificil`).
- **BUG ANTIGO achado e corrigido:** o sorteio "entre os lances próximos do melhor" usava as notas da raiz com poda alfa-beta; a quiescência devolve `beta` (fail-hard), então todo lance pior que o melhor voltava com nota == `alpha` e entrava na "margem". Efeito medido: com a dama preta pendurada, os níveis 2–4 pegavam-na só ~10% das vezes (escolha uniforme entre os 10 lances). Correção: nos níveis com margem > 0 cada lance da raiz é buscado com janela cheia (`-inf, +inf`) → nota exata; o Mestre (margem 0) mantém a poda. Consequência de produto: Amador/Intermediário ficaram MAIS fortes que o antigo Fácil/Médio; quem quer "não tira nada" usa o Monkey. Custo desprezível (profundidade ≤ 2 nesses níveis).
- **UI:** `S.nivelRival(n)` / `S.rivalSub(n)` (pt/en/es; "Monkey" fica igual nos 3 idiomas) substituem `rivalFacil/Medio/Dificil`; Jogar pergunta o nível com 5 `OpcaoNivel` (🐵 no Monkey, cores verde→vermelho por `Color.lerp`); o título da partida usa `S.nivelRival(widget.level)`. Em 360×640 a pergunta de nível rola (5 cartões).
- **Testes:** `ai_test.dart` ganhou o grupo "5 níveis" (Monkey nunca captura em 300 jogadas, nem peão, só captura quando forçado, 2..5 legais, escada de "pega a dama grátis": 0/≥50/≥80/100/100, nomes pt); `jogo_test`/`jogo_2p_test`/`jogar_perguntas_test` adaptados (Mestre = 5 = antigo Difícil = 3). Versão `0.26.0+35` — 1525 testes.

## 2026-12-04 — v0.25.0 (Tática, Defesa e Aberturas em perguntas)

- **`widgets/tema_nivel_screen.dart` (`TemaNivelScreen` + `TemaNivelItem`)**: a tela "tema → dificuldade" genérica. Mates, Tática e Defesa viraram só configuração (itens com `id`, título, legenda, ícone/emoji, cor e `contagem(level)`; `onStart(item, level)`; `legenda` e `rodape` opcionais). `itens`/`legenda`/`titulo` são FUNÇÕES avaliadas a cada build (textos por idioma + contagens do banco, que só existem após `onDbLoaded`). A API pública de `MatesHomeScreen`/`TaticaHomeScreen`/`DefesaHomeScreen` não mudou (main.dart intacto); Mates ficou `StatelessWidget` (rating e evolução vão no `rodape`).
- **`OpcaoNivel`** agora aceita `emoji` (além de `icone`) e `onTap` nulo = cartão desativado (50% de opacidade, sem seta, ripple desligado) — usado pelas aberturas "em breve". Tática/Defesa mantêm os emojis antigos (♟ ⚔ 💥 🛡 💎 ⚡ 🧯 🎯).
- **Aberturas** (`aberturas_home_screen.dart`, agora com estado + `PerguntasComPulso`): 0 = Fundamentos | Aberturas (Fundamentos empurra a página e recomeça em 0), 1 = tipo (4 `AberturaCor`, com contagem), 2 = lista das aberturas do tipo. Decisão de UX: após abrir uma lição, o fluxo volta ao passo 2 (lista do tipo), não ao 0, para estudar várias seguidas. Os textos dessa tela continuam só em pt (como já eram); só as 3 perguntas novas têm pt/en/es.
- **Defesa** tem 5 temas: em 360×640 o 5º fica abaixo da dobra (rola); Tática (3) cabe inteira.
- **Testes:** `app_bootstrap_test` (contagens > 0 agora por tema, na 2ª pergunta, via helper `_contagens` que lê "N problemas"); novo `perguntas_temas_test.dart` (11: Tática, Defesa, Aberturas, i18n). Gotcha: em Aberturas o texto "Aberturas" é também o título da barra e a ficha do resumo — localizar a opção dentro do `Scrollable`. Versão `0.25.0+34` — 1517 testes.
- **CI:** o evento de push do commit anterior (v0.24.0) chegou ATRASADO e rodou um build do `6012e65` depois do `workflow_dispatch`; ao cortar a release, conferir que o último run concluído é o do commit atual (`gh run list`) antes do `release.sh`, que pega o APK de `ci-latest`.

## 2026-12-04 — v0.24.0 (Mates em perguntas; casinha/engrenagem na partida)

- **Componentes compartilhados** em `widgets/perguntas_animadas.dart` (extraídos da tela Jogar): `ProgressoPerguntas`, `FichasResumo(fichas)`, `TrocaDePergunta(chave, child)`, `PerguntaAnimada`, `ApareceEscalonado`, `CartaoOpcao`, `OpcaoGrande`, `OpcaoNivel` e o mixin **`PerguntasComPulso<T>`** (passo, opção que pulsa, `escolher`/`irPara`/`voltarPasso`; o pulso é um `AnimationController` de 420 ms, sem `Timer`). Jogar e Mates só descrevem as perguntas. Próximas telas (Tática, Defesa, Aberturas) podem reaproveitar.
- **Mates** (`mates_home_screen.dart`): passo 0 = qual mate (1/2/3/aleatório, `OpcaoNivel` com legenda de UMA linha), passo 1 = dificuldade (contagem de problemas no lugar da legenda); escolher a dificuldade chama `onStartPuzzle(mate, nível)` ou `onStartSurpresa(nível)` e recomeça em 0. Rating (`_RatingChip`) e `_EvolutionCard` ficam abaixo, sempre. Saíram `_PuzzleCard`, `_SurpresaCard`, `_LevelButton` e o texto `escolhaDificuldade`.
- **Gotcha de layout:** com 4 cartões em 360×640 a legenda longa quebrava em 3–4 linhas (cartão de 108–132 px) e o 4º saía da tela; legendas de uma linha + `OpcaoNivel` com padding vertical 11 resolvem (o teste `cabe em 360x640` trava isso).
- **Partida** (`jogo_screen.dart`): novos `onHome` e `onConfig` opcionais (sem eles os ícones não aparecem — testes antigos intactos). Casinha = `Navigator.popUntil((r) => r.isFirst)` (`_irParaInicio` no `main.dart`); engrenagem contra o rival = `_abrirConfig` (a folha de configurações do app); em 2P a engrenagem continua sendo as opções da partida (`onConfig` ignorado). O título da AppBar ganhou `FittedBox(scaleDown)` para encolher em vez de cortar com mais botões.
- **CI:** o push do v0.24.0 não disparou o workflow sozinho (GitHub instável — 502 na API); resolvido com `gh workflow run "Build APK" --ref main` (roda no HEAD de main). Conferir sempre `gh run list` após o push.
- Testes: `mates_home_test.dart` reescrito (7), novo `jogo_barra_test.dart` (5), `app_bootstrap_test.dart` ajustado ao fluxo (mate → dificuldade). Versão `0.24.0+33` — 1506 testes.

## 2026-12-04 — v0.23.0 (tela Jogar em perguntas animadas)

- `screens/jogar_home_screen.dart` reescrita como **assistente de uma pergunta por vez**: `_passo` 0 = com quem (rival | dois jogadores), 1 = nível (rival) ou opções 2P (`OpcoesDoisJogadores` + Começar partida), 2 = cor (rival; **escolher a cor chama `onStart`** e recomeça em 0). Caminho rival = 3 passos, 2P = 2 (`_total`, bolinhas de progresso).
- **Animação sem `Timer`:** o "pulso" da escolha é um `AnimationController` (420 ms) cujo listener de `completed` avança o passo; as opções entram escalonadas por `_Aparece` (um controller por item, `Interval` com atraso `ordem*110 ms`, fade + sobe + `easeOutBack`); a troca de pergunta é `AnimatedSwitcher` (fade + slide) com `KeyedSubtree(ValueKey('$_passo-${_modo.name}'))`. Como tudo é dirigido por ticker, `pumpAndSettle` conclui o fluxo nos testes (um `Future.delayed` ficaria pendente e o settle voltaria antes).
- **Voltar:** seta do AppBar e `PopScope(canPop: _passo == 0)` voltam um passo; no passo 0 fecham a tela. Fichas animadas (`_Resumo`) mostram as respostas anteriores.
- **Cartões** (`_CartaoOpcao`): `Material`+`InkWell` DENTRO do `AnimatedContainer`/`AnimatedScale`, para o ripple escalar junto (com `Ink` fora da transformação o respingo não acompanhava).
- **i18n:** saíram `precisaoTreino`, `precisaoTreinoSub` e `nivelDoRival`; entraram `perguntaComQuem`, `perguntaNivel`, `perguntaCor`, `perguntaPartida2p` (pt/en/es). `voceJogaDe` continua (o `jogo_screen.dart` usa).
- **Testes:** novo `test/jogar_perguntas_test.dart` (9: 1ª pergunta sozinha e sem "Treino de precisão", sequência rival→nível→cor→onStart, fichas, escalonamento por opacidade, pulso/esmaecer, voltar, 2P, 360×640, i18n); `jogo_test.dart` e `jogo_2p_test.dart` adaptados ao novo fluxo. **Gotcha de teste:** o controller de entrada só começa no 1º tick — um `pump(Duration)` grande logo após criar o widget lê elapsed≈0; faça um `pump(16ms)` antes de amostrar.
- Versão `0.23.0+32` (README, pubspec) — 1497 testes.

## 2026-12-02 — v0.22.0 (opções 2P na partida)

- `widgets/opcoes_2p.dart` (`OpcoesDoisJogadores`, `compact:`) é o widget ÚNICO das opções 2P, usado na tela Jogar e no painel (bottom sheet) da partida; as chaves de prefs viraram `kJogo2pOrientacaoKey`/`kJogo2pTabuleiroKey` (mesmos valores `jogo2p_orientacao`/`jogo2p_tabuleiro_grande`, então nada se perde). `jogo_screen.dart` abre o painel pela engrenagem e persiste as escolhas; título em 2P = `S.doisJogadores`; inset de 16 nas seções fora do tabuleiro quando ele é grande. Testes: `test/jogo_2p_test.dart`. Também sobe o guarda `test/versao_doc_test.dart` (README "Versão atual" = pubspec).

## 2026-12-02 — Padronização de documentos (sem versão nova)

- `INICIO.md` fundido no `AGENTS.md` (§7 estado, §8 projeto); cópia velha em `docs/INICIO_ate_2026-12-02.md`. Novos: `CLAUDE.md`, `PROTOCOLO_VPS.md`,
  skills `publicar-xadrez` e `banco-de-problemas` (em `.claude/skills/`, com link em `/root/.claude/skills/`).
- Os docs estavam atrás do código: INICIO dizia v0.9.0, README "318 problemas / 969 testes", AGENTS "770 testes". Conferido em 2026-12-02: v0.21.0+30,
  **1486 testes**, `analyze` limpo, banco de mates = 750 (630 Lichess + 120 gerados), Tática 252, Defesa 417, 12 aberturas. Nome de exibição real = "Mateflow".
- GOTCHA: o CI (`build-apk.yml`) **não roda analyze nem test** — quem garante é a VPS antes do push.
- GOTCHA: push em `app/**` dispara o CI e mexe no release rolante `ci-latest`; docs na raiz/`docs/` não disparam. Por isso a padronização foi publicada
  sem o commit local T002 (opções 2P), que continua sem versão.
- `app/test/versao_doc_test.dart`: falha se o "Versão atual" do `README.md` ≠ versão do `pubspec.yaml` (provado alterando o README para v0.20.0).

## 2026-11-28 — v0.21.0 (modo Dois jogadores)

- `JogoScreen` ganhou `ModoJogo { contraRival, doisJogadores }` (default rival,
  testes antigos intactos) + `OrientacaoPecas` e `tabuleiroGrande`; em 2P a
  seleção/promoção usa `board.turn`, sem `MiniEngine`, e cada snapshot cobre
  1 ply (undo desfaz UM lance). `FimDeJogo` += `brancasVenceram/pretasVenceram`
  com `switch` exaustivo em `_StatusBar`/`_ResultCard`.
- `PieceIcon(deCabecaParaBaixo)` gira o ícone INTEIRO (sombra+SVG) com
  `Transform.rotate(pi)`; `ChessBoard(virarPretas, semMoldura)` só no 2P.
- Prefs novas `jogo2p_orientacao`/`jogo2p_tabuleiro_grande` (defaults
  comoEstá/false); chaves antigas intactas. Testes: `test/jogo_2p_test.dart`
  (16 widgets, inclui seletor de promoção girado e largura 393dp).

## 2026-09-27 — v0.20.0 (seletor de tabuleiro separado do tema)

- Cores do tabuleiro agora têm **override independente do tema**:
  `BoardStyle` (`lib/theme/board_style.dart`) com `lightSquare/darkSquare/
  select` opcionais (null = usa a paleta ativa) + `BoardService`
  (`lib/services/board_service.dart`, prefs `board_style`, espelha o
  `ThemeService`). `AppColors` ganhou `board`/`applyBoard` e os getters de
  tabuleiro resolvem o override — widgets continuam lendo `AppColors.x`
  (regra do AGENTS.md).
- Estilos: `doTema` (padrão, comportamento antigo) e `lichess`
  (#F0D9B5/#B58863 + seleção âmbar #FFE08A — o azul do Azul Royal brigaria
  com o marrom). Dicas/lance anterior já eram âmbar fixo no `chess_board`.
- GOTCHA: o `isLight` das coordenadas comparava `color == AppColors.lightSquare`
  — com override de tabuleiro a comparação quebra (e já era frágil com
  dica/lance). Agora vem da **paridade `(row + col)`** passada ao `_SquareCell`.
- Seletor em `Configurações → Tabuleiro` com mini-tabuleiro 2×2 de amostra;
  a raiz escuta `BoardService.instance.notifier` no `Listenable.merge`.
- Testes: `test/board_style_test.dart` (padrão, aplicação, persistência,
  tema não mexe no tabuleiro fixado, `byId`).

## 2026-09-19 — v0.19.0 (tela Mates compacta, rating para baixo)

- `mates_home_screen.dart`: cards de categoria com padding 9, ícone 40, título
  15, subtítulo 11 **`maxLines: 2` + ellipsis**, botões de nível com padding
  vertical 5; espaços entre cards 8→6; instrução com `maxLines: 2`.
- A **medalha de rating** saiu do topo e ficou abaixo do "Mate aleatório",
  junto do gráfico — o usuário autorizou ("no máximo o rating pode ficar para
  baixo"). As 4 categorias terminam dentro de 640px (teste com fonte de teste
  Ahem, que é MAIS larga que a real — logo no aparelho sobra espaço).
- GOTCHA de teste: a `Row` do cabeçalho do `_EvolutionCard` estourava em Ahem
  (296px disponíveis vs ~305 do texto) mesmo com o card abaixo da dobra — o
  `SingleChildScrollView` constrói todos os filhos e o overflow derruba o
  teste. Fix: título em `Expanded` + ellipsis (sem `Spacer`).
- Teste novo em `mates_home_test.dart`: viewport 360x640 e
  `getBottomLeft(Card do 'Mate aleatório') <= 640`.

## 2026-09-19 — v0.18.0 (home compacta, 5 categorias sem rolagem)

- `_BigButton`: padding vertical 26→11, ícone 58→46, título 21→18, subtítulo
  13.5→12 com **`maxLines: 2` + ellipsis** (traduções longas não esticam o card),
  chevron 30→26. Espaço entre cards 18→8; logo 84→60; paddings do corpo menores.
- Altura total estimada ~500px + AppBar (~556) → cabe em 360x640.
- Teste de regressão em `home_test.dart`: viewport **360x640** e
  `getBottomLeft(find.byType(Card).last).dy <= 640` — falha se a home voltar a
  exigir rolagem em tela pequena.

## 2026-09-19 — v0.17.0 (modo Jogar: partida completa + precisão por lance)

### Mini-motor de IA (`lib/engine/ai.dart`, Dart puro)
- Busca **negamax + alfa-beta + quiescência** (só capturas/promoções, cap 4) com
  avaliação **material + PSQT** (Michniewski) e ordenação **MVV-LVA**.
- Níveis do rival: **1** = prof. 1 + 30% de lance aleatório + sorteio entre os
  lances a 150cp do melhor; **2** = prof. 2 + sorteio a 60cp; **3** = prof. 3
  determinístico.
- Bench na VPS: análise prof. 3 ≤ ~90ms (4 posições); escolha do rival ≤ ~40ms.
  Celular é mais lento, mas a análise roda 1× por lance do jogador (aceitável).
- GOTCHA de performance: `Board.makeMove` re-checa legalidade (regenera TODOS os
  legais → O(n²) na busca). Adicionado `Board.makeMoveUnchecked` para lances já
  validados. **Nunca** usar com lance de entrada não confiável.
- Truque da análise: com poda no root, só o lance que sobe o alfa tem score
  exato; o lance jogado (se não subiu) é re-buscado de janela cheia. Filho
  buscado com alpha=-inf e sem beta-cutoff é exato — por isso não precisa
  buscar TODOS os root moves de janela cheia.

### Precisão (metodologia da Lichess — `lichess.org/page/accuracy`)
- Win% = `50 + 50*(2/(1+exp(-0.00368208*cp)) - 1)`, cp limitado a ±1000
  (mate = ±1000). Fonte: `scalachess/eval.scala` (`WinPercent`).
- Precisão do lance = `103.1668100711649*exp(-0.04354415386753951*perda)
  - 3.166924740191411 + 1`, clamp [0,100] (o +1 é o bônus de incerteza).
  Fonte: `lila/AccuracyPercent.scala`.
- **Limiares** (mesmos Judgements da Lichess): perda **<10pp = bom**;
  **10–20 = médio** (Inaccuracy); **≥20 = ruim** (Mistake/Blunder).
- Casos de mate (de `lila/Advice.scala`): perdeu mate forçado → 30pp (ruim);
  12pp se, mesmo sem mate, seguia ganhando >999cp. Permitiu mate → 30pp (ruim);
  12pp se já estava perdido (≤-1000cp). Mate apenas adiado → 0 (segue bom).
- ⚠️ A avaliação é rasa (prof. 3): pega peça pendurada e tática de 1–2 lances;
  não é Stockfish e não deve ser vendida como verdade absoluta em finais.

### Tela do jogo (`lib/screens/jogo_screen.dart`)
- Snapshot (FEN + tamanhos das listas) **a cada lance do jogador**; "Voltar
  lance" restaura e desfaz junto a resposta do rival. `_generation` invalida
  respostas pendentes (undo, nova partida, dispose) — sem isso, "Nova partida"
  durante o delay do rival aplicava um lance no tabuleiro novo.
- O snapshot é sempre da vez do jogador → ao voltar, `_thinking = false`.
- Fim de jogo: mate (vitória/derrota), afogado, **50 lances**
  (`Board.isFiftyMoveDraw`) e **material insuficiente**
  (`Board.isInsufficientMaterial`, movido para o motor — regra "regras só no
  engine"). Sem repetição tripla nesta versão (ver IDEIAS).
- Testes: `rivalDelay` e `analysisDepth` injetáveis (10ms/1) — senão o teste
  fica lento/flaky. Teste de layout em **360x640** pega overflow de verdade
  (botões do card final → `Wrap`; textos → `Flexible`+ellipsis).
- GOTCHA: adicionar um 5º card na home empurrou "Defesa" para fora do viewport
  padrão (800x600) dos testes antigos → `app_bootstrap_test.dart` ganhou
  `physicalSize` 800x1500. Home é scrollável; o usuário rola no aparelho.

## 2026-09-05 — v0.16.0 (3 temas Cread preenchidos)

### Novos temas
- 3 paletas preenchidas adicionadas a `AppPalette.all`: `terracotaBloco` (#FFF5E6/#B5652E), `noiteEstrelada` (#0B1026/#FFD54F) e `escuroPremium` (#0A0A0A/#FFC857). `lightSquare/darkSquare` sólidos, `hint` 60% branco nos escuros, 40% preto no claro. Total 6 temas; seletor em `Configurações → Tema` sem migração (chave `app_theme`).
- Tabuleiros com borda `border` 3px e contraste alto; BigButtons `surface` sólido + ícone `accent`.

## 2026-09-05 — Fluxo de entrega (REGRA OBRIGATÓRIA)

### Sempre enviar link direto do APK após push
- **REGRA:** Toda nova versão (commit+push em `main`) DEVE terminar com o envio do **link direto perene** ao usuário: `https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk`
- **Quando:** imediatamente após `git push origin main` (e, se for release versionada, após `scripts/release.sh vX.Y.Z` com CI verde).
- **Por quê:** usuário pediu explicitamente para nunca esquecer (2026-09-05). O link é o mesmo sempre (`latest/download/xadrez-mate.apk`), atualizado pelo `release.sh`.
- **Checklist:** `flutter analyze` + `flutter test` verdes → `git commit` + `git push` → `gh run watch` → `scripts/release.sh` → **enviar link**.
- Nunca deixar mudanças só locais; nunca terminar sem enviar o link.

## 2026-08-26 — v0.11.0 (temas trocáveis em runtime)

### Arquitetura de temas
- `AppPalette` (imutável, `lib/theme/app_colors.dart`) guarda **todas** as
  cores de um tema. Dois temas: `AppPalette.amber` (padrão) e
  `AppPalette.crimson` (Carmesim & Ouro). Adicionar tema = mais uma const em
  `AppPalette.all` (o seletor lê essa lista).
- `AppColors` deixou de ser `static const` e virou **fachada de getters** que
  leem a paleta ativa (`AppColors.apply(palette)`). Os widgets seguem usando
  `AppColors.x` (regra do AGENTS intacta) — mudou só a implementação.
- `ThemeService` (singleton, espelha o `I18n`): `ValueNotifier` que a raiz
  escuta; `load()` aplica antes do 1º build; `setPalette()` aplica + notifica +
  persiste em `shared_preferences` (chave `app_theme`).
- `main.dart`: raiz agora é `ListenableBuilder` com
  `Listenable.merge([I18n.notifier, ThemeService.notifier])` → trocar tema
  reconstrói o `MaterialApp` (o `AppTheme.dark` é getter, recomputa as cores).

### GOTCHA — `const` + cor não-const
- Tornar `AppColors.x` getter quebra **todo** `const` que embutia uma cor
  (`invalid_constant`) e os defaults de parâmetro (`this.color = AppColors.x`
  → `non_constant_default_value`). Foram ~42 sites. Achados por
  `flutter analyze` (o `const` costuma ser multi-linha: `const TextStyle(` numa
  linha, `AppColors.x` na de baixo — grep de mesma-linha NÃO pega).
- Fix: remover o `const` do construtor que embute a cor; para defaults, tornar
  o parâmetro `Color?` e resolver `color ?? AppColors.x` no `build`.

## 2026-08-17 — v0.8.0

### Mate aleatório (surpresa)
- Modo `surpresa` no PuzzleScreen: AppBar "Mate aleatório", header sem o
  contador de lances e sem as barrinhas de progresso (revelariam o N).
- Rating: `registrarResolucao(surpresa: true)` multiplica o delta por
  `bonusSurpresa` (1.3). Teste verifica a razão exata (zera o
  SharedPreferences entre os registros para o `esperado` não variar).
- Fila: mate 2 + mate 3 de todos os níveis, embaralhada (`main.dart`).

### Layout Leipzig
- Removido o `PieceStyle.emoji` (glifos renderizam inconsistentes:
  contorno/preenchido/3D conforme a fonte do aparelho). A leitura da
  preferência salva usa `orElse: () => PieceStyle.merida` — quem tinha
  'emoji' salvo cai no padrão sem quebrar.
- Peças baixadas de `lichess1.org/assets/piece/leipzig/` (o
  raw.githubusercontent do lila deu rate-limit 429; o CDN funciona).
  viewBox ~50 → scale 1.18 como o Merida.

### Dica amarela
- Cores de dica no ChessBoard: `#FFD54F` (clara) / `#E0A800` (escura).

## 2026-08-17 — v0.7.0

### UI sem rolagem na tela de jogo
- O `SingleChildScrollView` fazia o usuário rolar para ver o card de
  sucesso. Troca por `Column` + `Expanded(LayoutBuilder)`: o tabuleiro é
  `SizedBox(min(maxWidth, maxHeight))` — nunca estoura; tudo fica visível.
- Histórico SAN virou `SingleChildScrollView` horizontal (`reverse: true`
  mostra o lance mais recente à esquerda).
- Feedback com altura fixa (`SizedBox(height: 46)`) para não "pular".
- Botão "Próximo" virou `_RoundIconButton(Icons.arrow_forward)` que aparece
  na row de ações quando `_solved` — os testes que procuravam o texto
  "Próximo problema" foram atualizados para `find.byIcon`.

### Pausa do cronômetro
- `_togglePause`: cancela/recria o `Timer.periodic`; `_paused` bloqueia o
  tick dentro do timer (dupla proteção). O chip do AppBar mostra
  "MM:SS pausado" com ícone de pausa.

### Sessão mista (mate 2/3)
- No seletor, `_mate == 0` = misto: fila montada com mate 2 + mate 3.
- Meta de tempo agora é a SOMA dos tempos-alvo de cada problema da fila
  (antes usava o alvo do primeiro — errado para sessões mistas).

## 2026-08-17 — v0.6.0

### Sessão de treino
- `SessionScreen` reusa o `PuzzleScreen` (key por `sessao-{id}-{index}`);
  o callback `onSolved` acumula estatísticas; o avanço ocorre SÓ no botão
  "Próximo problema" (senão contaria duas vezes — o `onNext` apenas avança).
- Meta de tempo da sessão = soma dos tempos-alvo (10/25/60 por problema).
- `findAncestorStateOfType` no seletor para chamar `_startSession` do app.

### Gráfico de evolução
- `RatingChart` (CustomPainter): normaliza pelo min/max do histórico,
  linha de referência em 1000, área com gradiente. Sem dependência externa.
- Histórico persistido no `shared_preferences` como JSON
  `[{r: rating, t: timestamp}]` — carregado com tolerância a corrupção.

## 2026-08-17 — v0.5.0

### Cronômetro / dica / rating
- **Timer** precisa de `dispose()` cancelando (`_timer?.cancel()`) — senão
  vaza em testes/widgets; `_resetState()` sem setState p/ uso no initState,
  `_reset()` = `setState(_resetState)` p/ botões.
- **Testes com Timer.periodic**: `pumpAndSettle` avança o relógio fake — pode
  disparar 1 tick do cronômetro entre o tap e a assert (elapsed 0 → 1). Não
  asserte `elapsed == 0` após refresh; asserte `lessThan(antes)`.
- **Rating** (`lib/services/rating_service.dart`): Elo com resultado contínuo
  [0.15, 1.0]; K=24; esperado = 1/(1+10^((rp-rj)/400)); tempo-alvo 10/25/60s;
  erros 0.8^n; dicas 0.6^n. Singleton com `ValueNotifier` p/ a home atualizar.
  Testes em `test/rating_test.dart` (mock de SharedPreferences).
- **Rating por problema**: todos os problemas do banco têm `rating` (real dos
  Lichess ou estimado por (mate, nível) no `puzzle_gen.py`).
- **Dica**: `Board.moveFromUci()` (parser UCI→Move legal) + `sanFor()` para o
  texto; destaque verde no tabuleiro (`hintFrom`/`hintTo` no ChessBoard).
- **Botão refazer quebrado**: o `_reset` antigo mutava o estado SEM setState —
  a UI não rebuildava. Fix: `setState(_resetState)`.

## 2026-08-17 — v0.4.0

### Assinatura de release (o bug do "pacote em conflito")
- O `flutter create` padrão assina RELEASE com a chave **debug**; no GitHub
  Actions o debug keystore é gerado novo a cada execução → **assinatura
  diferente a cada build** → o Android recusa instalar por cima
  ("pacote em conflito").
- **Correção**: keystore de upload própria (`app/android/app/upload-keystore.jks`,
  alias `upload`, gitignored) com a senha em `key.properties` (gitignored) e o
  backup nos secrets do GitHub (`KEYSTORE_BASE64` + `KEYSTORE_PASSWORD` — o
  workflow já decodifica e injeta). `build.gradle.kts` usa `signingConfig
  release` se `key.properties` existir; sem ele, cai em debug (tolerante).
- ⚠️ A troca de assinatura exige **desinstalar o app antigo UMA vez** (limitação
  do Android); depois, atualizações com o mesmo versionCode crescente instalam
  por cima.
- **Guardar backup da keystore** — sem ela, não dá para atualizar por cima.
  Fonte da verdade: o secret `KEYSTORE_BASE64` no repo.

### Renome para Mateflow
- Nome de exibição: `android:label="Mateflow"` no manifest + `title` do
  MaterialApp. `applicationId` (`com.vinyapps.xadrez_mate`) NÃO muda — mudar
  criaria outro pacote (novo conflito).

## 2026-08-17 — v0.2.0

### Importação do banco do Lichess (tools/import_lichess.py)
- **FORMATO do CSV (pegadinha central)**: "FEN is the position before the
  opponent makes their move. The position to present to the player is after
  applying the first move to that FEN. The second move is the beginning of
  the solution." Ou seja: o JOGADOR controla o lado OPOSTO ao do FEN; a
  posição do puzzle = `FEN + moves[0]`; os lances do jogador são
  `moves[1], moves[3], ...` (índices ímpares). Importar o FEN direto gera
  0 aceitos.
- **Bug do nó terminal**: ao percorrer a linha do Lichess na árvore, o
  verify() devolvia o NÓ TERMINAL (só as chaves do último lance) em vez da
  RAIZ — o validador pegou: chaves do nó profundo ilegais na posição raiz.
  Devolver `sol["tree"]` (a raiz completa).
- **Níveis por terços de rating** dentro de cada categoria (não thresholds
  globais): mate1 nível3 começa ~900, mate3 nível3 ~1600 — o rating é relativo
  à categoria.
- O lichess "mateIn1" permite VÁRIOS lances de mate (todas são chaves) —
  compatível com nossa árvore (todas as chaves de mate aceitas).

## 2026-08-16 — v0.1.0

### Motor de xadrez (Dart)
- **Geração de lances legais**: gere pseudo-lances e filtre "rei de quem move
  não pode ficar em xeque" usando o **mover** (turno ANTES do lance), não o
  turno depois — bug clássico que invertia a filtragem (todos os lances com
  xeque eram descartados).
- **Cavalo/rei**: use deltas `(df, dr)` com verificação de fileira E coluna —
  offsets numéricos (17/15/10/6…) quebram nas bordas (wrap de fileira).
- **Roque**: no `makeMove`, a **torre** vai para `to-1`/`to+1` (não o rei!);
  o undo precisa restaurar a torre na casa original ANTES de limpar as casas
  intermediárias.
- **Ataque de peão**: branco ataca (f±1, r-1); preto (f±1, r+1) — fácil de
  inverter.
- **En passant**: o peão capturado fica ATRÁS do destino (`to ± 8`); no undo,
  restaurar nessa casa e limpar o destino.
- **SAN de promoção**: `d8=Q+` — sufixo de xeque/mate depois da peça.

### Validação cruzada (a técnica que salva)
- Gere uma **referência externa** (python-chess) com lances legais de posições
  (banco + casos especiais + jogos aleatórios) e compare como conjunto no
  teste Dart. Pegou TODOS os bugs acima de uma vez.
- O gerador do banco usa a mesma biblioteca (python-chess) para a árvore de
  solução — a árvore cobre TODAS as respostas legais do oponente; o validador
  (`tools/validate_db.py`) percorre a árvore inteira conferindo legalidade,
  cobertura e xeque-mate.

### Geração de problemas
- Posições aleatórias puras têm baixa densidade de mate em ≤3 (24/4000
  tentativas). **Geração construtiva** (rei no canto + escudos + atacante que
  dá xeque + defensor) rende muito mais (52 mate-1 em ~80 tentativas).
- O espelhamento (`board.mirror()` do python-chess) **dobra** a variedade e
  balanceia brancas/pretas a jogar (60/60).
- Categoria exata: o solver tenta profundidades 1, 2, 3 **em ordem** e para na
  primeira que resolve — posição com mate em 1 nunca entra como mate em 2.

### App
- `PuzzleScreenState` é público (não `_...`) para testes de fluxo via
  `tester.state<>()`; expor `@visibleForTesting` getters (board, node, solved).
- Viewport de teste padrão (800x600) é menor que o tabuleiro → definir
  `tester.view.physicalSize` + `devicePixelRatio = 1.0` (e reset no teardown).
- `flutter_launcher_icons` gera os mipmaps do launcher (ícone com cavalo ♞).
- Peças Merida/Cburnett: baixadas de lichess (`lila/piece/merida`) e Wikimedia
  Commons (`Chess_*t45.svg`); Emoji usa glifos Unicode (♞/♘) com sombra.

### FEN (gotcha do teste)
- FENs inventadas em testes deram dor de cabeça (peão no e5 já jogado, bispo
  f1 já movido, peões bloqueando a diagonal do bispo). Prefira FENs **do banco
  validado** ou monte com cuidado e confira o roundtrip `fen -> parse -> fen`.
