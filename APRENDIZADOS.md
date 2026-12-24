# APRENDIZADOS — notas técnicas e gotchas do Mateflow

## 2026-12-24 — v0.52.0 Relógio no meio da partida e logos no mesmo padrão

- **Botão que passa a partida apagado está no lugar errado.** O Pausar só servia com relógio, e o dono joga sem. O Relógio (liga e desliga) faz o que ele fazia e o que faltava. Tom novo do botão redondo: `TomBotao.ligado`, para opção que está valendo.
- O dono pediu "me diga primeiro antes de fazer": maquete por cima da foto da tela de verdade, mais os desenhos prontos, e um "Sim" bastou para tudo.
- **CI vermelho com "429 Too Many Requests"** (Maven Central) não é nosso: esperar um minuto e `gh run rerun <id> --failed`. O `ci-latest` fica com o APK anterior até lá; não rodar o `release.sh` antes do verde.
- Brilho borrado com Pillow: camada transparente **preta** suja de cinza o que é claro. Em peça branca, escurecer a borda em vez de clarear o meio.

## 2026-12-24 — v0.51.0 Trilha: voar se explica na hora

- **Regra que muda no meio do jogo precisa ser dita no momento em que muda.** O dono viu o rival voar e escreveu: "Essas jogadas na diagonal não entendo quando ocorrem nem porquê". A regra estava no Tutorial, nas lições e nas Regras; na hora, o aviso dizia "O rival moveu uma peça" e a recusa, "Ela só anda para um ponto vizinho".
- **Desenho errado ensina errado:** o rastro reto de quem voou parecia uma jogada na diagonal, que o jogo não tem. Virou um arco pontilhado (`_caminho`), e a peça anda por ele.
- **Texto que nunca aparece:** a explicação da contagem do impasse estava em `_ajuda()`, que perde para "O rival moveu uma peça". Texto de ajuda se confere jogando, não só na lista de textos.
- Teste com o rival Avançado: ele evita deixar o outro com três peças antes da hora. Para obrigar uma captura, usar o Iniciante com semente fixa.

## 2026-12-24 — v0.50.0 Trilha na madeira do Go, sem aviso de perigo

- **Ajuda que aparece sozinha entrega a jogada.** O ponto vermelho (onde o rival fecharia) foi pensado para o leigo e vinha ligado; na primeira partida o dono mandou tirar. Ajuda no jogo, só quando pedida.
- **Trocar o fundo é trocar o contraste de tudo o que fica em cima.** No amarelo sumiam as linhas claras, o dourado (peça que anda, destino, dica, trilha fechada), o rastro preto da última jogada e a conta do impasse no meio do tabuleiro, que mora em outro arquivo (`CentroTrilha`) e nenhum teste acusa. Conferir numa bancada só: um tabuleiro por situação, com peça preta e branca, do lado da referência (aqui, o Go).
- Ponto vazio escuro do tamanho do antigo (claro) parecia peça preta: de 0,55 para 0,36 do raio da peça.
- Linha com transparência escurece onde duas se encontram; usar a cor já misturada (`Color.lerp`).
- A receita do logo estava só numa pasta temporária. Arte gerada por código mora em `tools/` (hoje, `gen_logos.py`).

## 2026-12-24 — v0.49.0 Trilha, pedras de um tamanho só e três temas

- **"Botão" do tabuleiro é a pedra.** Em 07/12 o dono reclamou dos "botões" grandes do 9×9 e das lições; a v0.29.1 encolheu o tabuleiro e a v0.29.2/3 encolheram os botões de baixo. Hoje ele mandou fotos das três telas: era a **pedra**. Palavra que pode ser duas coisas se confere na foto ou pela conta: nas fotos, os botões de baixo do 9×9 eram *menores* que os do 13×13, o contrário da queixa.
- **"Tema atual" era o do aparelho dele, não o padrão do código.** Supus Azul Royal e ia tirar o que ele usa (Escuro Premium); a cor de fundo do print (`#0A0A0A`) desfez o engano. Preferência que fica no aparelho não se deduz do código.
- **Tema claro num app que nasceu escuro:** `AppTheme` usava `Brightness.dark` para todas as paletas e `Colors.black` fixo sobre o destaque; agora a paleta diz `brilho`, `onAccent` e a letra de título. Letra com um peso só (Fraunces 600) pedida em w900 é engrossada à força e deforma o "?": declarar o peso no `pubspec` e usar `pesoTitulo`.
- **Regra em dois lugares só com prova:** a busca do rival refaz as regras da Trilha sobre bits. O motor é comparado com uma versão em Python escrita por outro caminho (453 posições, os três fins de rodada) e com a contagem de sequências (24, 552, 12.144, 255.024, 5.140.800); a busca é comparada com o motor.
- Aviso de "terminou" de um comando com `setsid` é do lançador, não da suíte: conferir `EXIT=` e "All tests passed" no log.
- Sombra e `Image.asset` no teste: `debugDisableShadows = false` só na hora da foto (e de volta a `true`, senão o teste falha); figura de `assets/` só carrega dentro de `tester.runAsync`.

## 2026-12-22 — v0.48.1 Ordem da partida conferida com o Tutorial

- O dono perguntou se o modo Jogar segue o Tutorial. A mão do Tutorial refeita no motor deu os mesmos números, e 8.912 mãos simuladas (Fácil e Difícil) só passaram por aposta1 → contas → aposta2 → escolha → completar → fim, com os atalhos previstos: desistência e alguém com 0 fichas. Nenhuma regra mudou.
- **O motor certo com texto velho parece ordem errada:** `avisoRival` só era limpo na mão nova, e "Rival pagou." da 1ª aposta aparecia na aposta final. Aviso de uma fase precisa ser limpo ou identificado quando a fase muda.
- `Partida.semApostas` (alguém com 0 fichas) e `Partida.desistenciaEm` (fase da desistência) servem à tela. Motor sem Flutter roda com `dart --packages=.dart_tool/package_config.json arquivo.dart`: simulação em segundos, sem a suíte.

## 2026-12-22 — v0.48.0 Tutorial "Holofote na mesa"

- Opção A da galeria, escolhida pelo dono, com uma frase por passo (`docs/img/equation-hl/tutorial.png`). Cada `PassoMao` diz a `Cena`, o `Foco` (o que fica aceso) e as cartas `novas…` (moldura dourada). As contas exibidas saem do motor (`melhorConta`); os textos com número são conferidos por teste.
- **A cena vai num `FittedBox` com largura fixa:** nunca rola nem estoura, só encolhe. Com a letra do aparelho em 1,5× as caixas de altura fixa estouravam; a mesa é desenho, então usa `MediaQuery.withNoTextScaling`, e o balão respeita a letra grande. Há teste em 320×568 com 1,5×.
- `MontadorConta.naMesa` = versão compacta sobre o feltro; a da partida não mudou. As peças de cartas são as mesmas nas duas.
- `TextPainter` não herda a fonte do tema: passar `DefaultTextStyle.of(context).style.fontFamily`.

## 2026-12-22 — v0.47.1 Tutorial: passo "Casos especiais"

- `PassoMao.mesa: false` = passo só de texto, sem a mesa (vazia, ela não ensinava nada e ficava cortada embaixo).
- **Teste de "cabe sem rolar" com muito texto depende da fonte:** a de teste é bem mais larga que a Roboto; passou com `FONTES` e reprovou na suíte. Conferir o ajuste pela prévia com a fonte real; no teste, afirmar algo que não dependa da fonte.
- Suíte em segundo plano: `comando; tail` devolve o código do `tail`. Guardar `r=$?` e terminar com `exit $r`, e só publicar se o log tiver "All tests passed".

## 2026-12-22 — v0.47.0 Equation HL conferido com os episódios 10 e 11

- **Causa:** a regra "sem conta no fim do tempo, perde a mão" veio de um site de fãs (devilstable.app) e entrou no regulamento como regra da série. A legenda dos episódios mostra o contrário. **Fonte para regra da série = a legenda do episódio;** site de fãs e resumo do ChatGPT são pista.
- **Feito:** `Fase.completar` entre a escolha e o fim (`escolherLado` trava o lado e já faz o rival declarar; `revelar` ou `entregar`). O `MontadorConta` some da tela durante a aposta e o `State` se perde: `_guardar` salva a `Montagem` de cada aba e a devolve por `inicial`.
- **Três botões na escolha:** em `Wrap`, o tema (largura mínima) os empilhava e a mesa rolava; agora são `Expanded` numa linha, e o teste confere que a mesa não rola.
- Texto que descreve desenho envelhece: uma lição ainda dizia que a cor era "o tracinho embaixo do número" (mudou na v0.45.0). Mudou o desenho da carta, procurar a descrição nas lições, no Tutorial e no regulamento.

## 2026-12-22 — Auditoria dos documentos (Bíblia + auditoria de prompt, Opus 5.6)

- **Errado:** o §4 dizia que o CI compila com `--dart-define=LAB=true` (não existe no workflow); mandava trocar a versão do README depois do release, o que reprovaria o `versao_doc_test`; o §7 dizia que os 5 cartões do xadrez cabem em 360×640 (o 5º rola desde a v0.31.0); o §8 listava uma tela removida e punha Aberturas fora da home; o PROTOCOLO_VPS dizia que o CI gera AAB; o IDEIAS listava como futuro o que já saiu (som, dica no Jogar, temas de tabuleiro) e contava com a sessão de treino, que saiu na v0.8.0.
- **Causa:** o §7 acumulava "publicado na vX" a cada versão (ontem eu mesmo acrescentei mais sete linhas), e o estado de hoje sumia no histórico. **Agora:** §7 = só o estado de hoje; histórico no `ATUALIZACOES.md`; lição que continua valendo vai para o §2.
- **Esquecido no diário e agora no §2 ou na skill:** conferir o `headSha` do run antes do `release.sh`; `setsid` na suíte em segundo plano; medir com `getSize`; nada de animação infinita; ícones do Go por posição.
- `CLAUDE.md` importa o `AGENTS.md` (`@AGENTS.md`, forma oficial): com `CLAUDE.md` presente, o Claude Code não lê o AGENTS sozinho. Testado numa sessão sem ferramentas, que citou o commit do §7. Por isso o AGENTS tem de continuar curto.
- Diário até a v0.38.2 movido, sem mudar o texto, para `docs/aprendizados/v0.1_a_v0.38.md`.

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

---

Entradas mais antigas (v0.1.0 a v0.38.2): [`docs/aprendizados/v0.1_a_v0.38.md`](docs/aprendizados/v0.1_a_v0.38.md).
