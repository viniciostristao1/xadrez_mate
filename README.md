# ♞ Mateflow (Xeque-Mate)

Treinador de xadrez para Android (marca **VinyApps**): problemas de **mate em 1, 2 ou 3 lances**, **Tática**, **Defesa**, **Aberturas** e **Jogar**
(contra a IA ou em **dois jogadores** no mesmo celular), com tabuleiro que marca as casas legais, aviso imediato de lance errado e rating estilo Elo.

**Versão atual:** `v0.46.0` — Equation HL ganhou o **Rascunho** (botão de folha ao lado da lâmpada): passo a passo de divisão e raiz quadrada para treinar cálculo mental; o relógio pausa enquanto ele está aberto. Antes: Equation HL com cartas de baralho (valor no canto, símbolo do naipe no centro) e botões de aposta novos (valor grande no meio, − e + redondos, Passar/Apostar embaixo). Antes: Equation HL: ao trocar entre Conta do 1 e Conta do 20, as cartas já montadas acompanham. Antes: o aviso explica quando cada um vence o seu lado (pote dividido). Antes: Equation HL mostra quem ganhou cada rodada (aviso grande, ✓ no lado vencido e histórico de fichas). Antes: Equation HL cabe na tela sem rolar (cartas numa linha, aposta numa linha só). Antes: Equation HL com mesa de jogo (feltro, placas e fichas) e tutorial melhor diagramado. Antes: cartas maiores no Equation HL e **Tutorial** com letra maior. Antes: regulamento do Equation HL separa regras da série das adaptações do app. Antes: **Equation HL mais fiel à série** (sorteio só antes da 1ª mão e depois alterna, 90 s em qualquer nível, carta especial extra é descartada). Antes: **Equation HL com as regras do programa** (contas antes da aposta final, × obrigatório, 90 s no Difícil), tutorial "Uma mão completa" e tela de Regras. Antes: **novo jogo Equation HL** (pôquer de contas: chegue perto de 1 ou de 20), contra o rival e com lições, no 3º logo da tela inicial. Antes: **caixa do cabeçalho mais compacta** (menos espaço em cima e embaixo, fonte e bolinha menores). Antes: **cabeçalho dos problemas reorganizado** (a caixa só tem "Pretas jogam" e a bolinha; "Problema N" fica em cima e o lance embaixo, fora da caixa). Antes: **novo cabeçalho dos problemas** (cartão único: "Problema N · nível" fino, "Brancas jogam" em destaque, peça da cor e barrinhas de lance). Antes: **tipografia do cabeçalho dos problemas** (categoria em negrito forte, "Problema N · nível" em fonte fina). Antes: **Go com início igual ao do xadrez**: Retomar partida (a partida de Go fica salva), Nova partida com o último nível, tabuleiro e cor, e botões para trocá-los. Antes: **partida em andamento** (Retomar partida / Nova partida) e botões de nível e cor que lembram o último jogo. Antes: **Refazer lance**, **lâmpada de dica** (melhor lance do nível Mestre) e seleção em azul. Antes: **animações por todo o app** (peças deslizam, captura, xeque pulsando, confete na vitória, rating contando, seta e "Ver a linha" nas aberturas, vibração e sons opcionais). Antes: **Go** (jogo chinês): tutorial animado com 14 lições e balões de dica, placar sempre visível durante a partida, partida livre (dois jogadores ou contra o rival, em 3 níveis) e 3 lições de táticas. Na tela inicial, toque no logo de **Xadrez** ou de **Go** para escolher; os cartões entram animados e são maiores.

- **Problemas verificados:** 750 mates (630 do Lichess + 120 gerados), Tática (252) e Defesa (417). Os do Lichess são de partidas reais (banco oficial, CC0);
  cada mate tem a árvore completa de solução (todas as respostas legais do oponente têm continuação exata). Contagens conferidas nos JSON em 2026-12-02.
- **Peças** em 3 estilos (Merida, Cburnett, Leipzig), **6 temas** de cor e seletor de **tabuleiro** (do tema ou Lichess marrom); idiomas **pt / en / es**.
- **Regras de xadrez puras:** cavalo só faz "L", cravada não expõe o rei, roque não atravessa xeque, en passant, promoção com escolha de peça.
- **Feedback imediato:** lance errado avisa na hora e volta ao último lance correto; resolver tudo mostra "Xeque-mate!".

## Instalar

Baixe o APK mais recente (link perene, repositório público, sem login):

```
https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk
```

## Desenvolvimento

- App: `app/` (Flutter 3.44.7, Dart 3.12.2). Motor de xadrez puro: `app/lib/engine/chess.dart`, testado contra o python-chess
  (`app/test/data/legal_moves.json`).
- Banco de problemas: gerado e validado em `tools/` (python-chess).
- Build do APK: só no GitHub Actions (nuvem); a VPS não compila Android.
- **Regras, fluxo de release e estado atual:** [`AGENTS.md`](AGENTS.md). Limites da VPS: [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md).
  Histórico: [`ATUALIZACOES.md`](ATUALIZACOES.md) (usuário) e [`APRENDIZADOS.md`](APRENDIZADOS.md) (técnico).
