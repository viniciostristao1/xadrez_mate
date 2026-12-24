# ♞ Mateflow (Xeque-Mate)

Treinador de xadrez para Android (marca **VinyApps**): problemas de **mate em 1, 2 ou 3 lances**, **Tática**, **Defesa**, **Aberturas** e **Jogar**
(contra a IA ou em **dois jogadores** no mesmo celular), com tabuleiro que marca as casas legais, aviso imediato de lance errado e rating estilo Elo.

**Versão atual:** `v0.52.0` — na Trilha, o relógio liga e desliga no meio da partida; Go e Equation HL com desenho novo na tela inicial. O histórico completo está em [`ATUALIZACOES.md`](ATUALIZACOES.md).

- **Jogar xadrez:** rival em 5 níveis (do Monkey ao Mestre) ou dois jogadores, com nota de precisão por lance, dica, refazer lance e partida salva.
- **Go (jogo chinês):** tutorial animado com 14 lições, partida (2 jogadores ou contra o rival em 3 níveis), placar sempre visível e partida salva.
- **Equation HL** (de *O Jogo do Diabo*): pôquer de contas, chegue perto de 1 ou de 20. Contra o rival, com Tutorial, 9 lições, regulamento e Rascunho de cálculo mental. Guia técnico: [`docs/equation-hl.md`](docs/equation-hl.md).
- **Trilha** (*Nine Men's Morris*, com as regras da final de *O Jogo do Diabo*): melhor de três contra o rival em 3 níveis ou em dois jogadores, dica que
  explica o motivo, Tutorial jogado no tabuleiro, 14 lições e regulamento. Guia técnico: [`docs/trilha.md`](docs/trilha.md).
- **Problemas verificados:** 750 mates (630 do Lichess + 120 gerados), Tática (252) e Defesa (417). Os do Lichess são de partidas reais (banco oficial, CC0);
  cada mate tem a árvore completa de solução (todas as respostas legais do oponente têm continuação exata). Contagens conferidas nos JSON em 2026-12-22.
- **Peças** em 3 estilos (Merida, Cburnett, Leipzig), **3 temas** de cor (Escuro Premium, Colheita, Noite) e seletor de **tabuleiro** (do tema ou Lichess marrom); idiomas **pt / en / es** (Go, Equation HL, Trilha e o conteúdo de Aberturas só em português).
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
  Histórico: [`ATUALIZACOES.md`](ATUALIZACOES.md) (usuário) e [`APRENDIZADOS.md`](APRENDIZADOS.md) (técnico; o antigo em `docs/aprendizados/`).
