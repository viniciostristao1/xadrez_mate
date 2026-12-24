# IDEIAS — planos e futuro do Xeque-Mate

Só o que ainda **não** foi feito (revisado em 2026-12-24). Ao entregar um item, apagar daqui; o que já saiu está no [`ATUALIZACOES.md`](ATUALIZACOES.md).

## Problemas (Mates, Tática, Defesa)

1. **Modo racha:** sessão cronometrada em que o tempo é a nota, com recorde local. O tempo-alvo já existe; a
   antiga sessão de treino saiu na v0.8.0 (virou o Mate aleatório).
2. **Mais estatísticas:** erros por categoria, taxa de acerto por nível, melhor sequência.
3. **Contador de erros por problema:** mostrar no fim "resolvido em X tentativas".
4. **Modo "lado contrário":** resolver com o tabuleiro virado.
5. **Mais problemas:** outras sementes do gerador e clássicos famosos (Anastasia, Boden, Legal, Arabian…) com FEN verificada. Hoje são 750 mates.
6. **Dificuldade por padrão de mate** (corredor, cavalo, afogado…): exige etiquetar posições no gerador.
7. **Mais cores de tabuleiro** (verde, madeira…): entram como novos `BoardStyle`.

## Modo Jogar

1. **Repetição tripla:** o empate automático cobre afogado, 50 lances e material insuficiente; falta a repetição (precisa de chave de posição no `Board`).
2. **Revisão pós-partida:** lista dos lances ruins e médios com o melhor lance, podendo reviver cada posição.
3. **Rating do modo Jogar:** Elo próprio contra os níveis do rival, separado do rating dos Mates.
4. **Começar de uma abertura** (reusar o `AberturasDb`) em vez da posição inicial.
5. **Relógio** (ex.: 10 min + incremento), medindo também a precisão sob pressão.

## Go

1. **Marcar pedras mortas** na contagem final.
2. **en/es** (hoje só pt-BR).

## Trilha

1. **en/es** (hoje só pt-BR).
2. **Leitor de tela:** dizer o que há em cada ponto do tabuleiro (vale também para o Go).

## Todas as telas de jogo

1. **Nome embaixo dos botões redondos** do xadrez, como na Trilha (`BotaoRedondo(legenda:)`): perguntar ao dono se gostou lá.

## Loja

- **Play Store:** seguir o caminho do CarLog (AAB no lançamento; o CI hoje só gera APK).

## Decisões em aberto

- Revelar o lance certo depois de 2 erros? (hoje: nunca — só avisa).
- A resposta do oponente é aleatória entre as legais; seria interessante
  escolher a "mais resistente" (linha mais longa) para treinar mais?

## Equation HL — pendências e ideias (2026-12-21)

Detalhes em [`docs/equation-hl.md`](docs/equation-hl.md), seção 7.

1. **Rascunho, 2ª versão:** √√ (duas raízes no mesmo número) — pedido do dono.
2. **Partida salva** — hoje sair da mesa perde as fichas.
3. **Dois jogadores** no mesmo celular e **i18n** (só pt-BR).
4. Renomear `equacao_mao_screen.dart` para `equacao_tutorial_screen.dart`.
