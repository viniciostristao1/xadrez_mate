# Trilha — guia do jogo (para quem mexer nele)

Quarto logo da home (Xadrez · Go · Equation HL · **Trilha**). É o *Nine Men's Morris*, primeiro jogo da final da 1ª temporada de **O Jogo do Diabo**
(*The Devil's Plan*, Netflix, episódio 12, Ha Seok-jin × Orbit). O dono pediu, em 24/12/2026, as **regras da final da série**, no estilo dos outros
jogos, com dica e tutorial completo. "Trilha" é o nome do jogo no Brasil; a mesma palavra vale para as três peças em linha.

## 1. O regulamento é um só

`app/assets/trilha_regras.md` é o arquivo que o app mostra em Regras. Ele separa **as regras da série** das **"Adaptações deste app"**; regra nossa nunca
entra como regra da série. Mudou regra → mudar nos cinco lugares:

1. `app/assets/trilha_regras.md`
2. `app/lib/engine/trilha.dart` (rodada) ou `trilha_partida.dart` (rodadas e placar), e a cópia rápida dentro de `trilha_ia.dart`
3. `app/lib/data/trilha_passos.dart` (Tutorial e 14 lições)
4. `tools/gen_trilha_reference.py`, e gerar de novo `app/test/data/trilha_reference.json`
5. este arquivo

## 2. Mapa de arquivos

Caminhos a partir de `app/lib/` (os de `test/`, a partir de `app/`).

| Arquivo | O que é |
|---|---|
| `engine/trilha.dart` | `PosicaoTrilha` (imutável): jogadas permitidas, motivo de cada toque que não vale, trilhas, ameaças e fim da rodada. Conjuntos de pontos são bits de um `int` |
| `engine/trilha_partida.dart` | `PartidaTrilha`: rodadas, placar, desfazer/refazer, guardar e retomar |
| `engine/trilha_ia.dart` | rival em 3 níveis (busca alfa-beta; o Avançado para em 60 mil posições) |
| `engine/trilha_dica.dart` | a melhor jogada **e o motivo**, em uma frase |
| `data/trilha_passos.dart` | os passos do Tutorial (25) e das 14 lições |
| `screens/trilha_home_screen.dart` | entrada do Jogar, lista de lições e a rota do Tutorial |
| `screens/trilha_guia_screen.dart` | conduz uma lista de passos: serve ao Tutorial e às lições |
| `screens/trilha_jogo_screen.dart` | a partida: aviso do alto, relógio, botões, cartão do fim |
| `widgets/trilha_tabuleiro.dart` | o tabuleiro desenhado e animado; `GeoTrilha` dá a posição de cada ponto |
| `widgets/trilha_faixa.dart` | faixa de cada jogador, `MesaTrilha` (tabuleiro + faixas) e o texto do vão do meio |
| `services/trilha_partida_service.dart` | o que fica no aparelho: partida em andamento, ajustes, lições feitas |
| `test/trilha_test.dart`, `trilha_licoes_test.dart`, `trilha_telas_test.dart` | regras, rival e dica; passos do guia; telas |

Comuns a outros jogos: `widgets/tutorial_holofote.dart` (barra e balão, com o Equation HL), `screens/regras_screen.dart`, `widgets/botao_redondo.dart`
(com o xadrez) e `widgets/pedra.dart` (com o Go).

## 3. Regras da série e de onde vêm

Fonte: legenda em inglês do episódio 12 (springfieldspringfield.co.uk, `the-devils-plan-2023`, s01e12), consultada em 24/12/2026 por um agente que leu a
página e devolveu as falas citadas. A Namuwiki (página do 7º dia) diz o mesmo nos trechos que a busca mostrou; a página em si recusa leitura automática.

| Regra | Fala |
|---|---|
| 9 peças cada, 24 pontos | "given nine black markers and the other is given nine white markers"; "one of the 24 empty dots" |
| Quem começa joga de pretas (1ª rodada) | "Seok-jin will go first and play with the black markers" |
| Ninguém move antes de todas estarem postas | "may not move a marker that has already been placed until all markers are on the board" |
| Três em linha tiram uma peça, ao pôr e ao mover | "they may choose and remove one of the opponent's markers" |
| Peça em trilha não sai | "those markers may not be removed. The player must choose a different marker" |
| Move ao ponto vizinho, na mesma linha | "to a neighboring dot on the same line" |
| Com três peças, qualquer ponto vazio | "They may move their markers to any empty dot on the board" |
| Perde sem movimento ou com duas peças | "unable to move their markers or is left with only two markers" |
| Impasse | "left with three markers and the stalemate continues for more than ten turns, the player with fewer markers loses" |
| Melhor de três | "The player who wins two rounds first will win" |
| 90 segundos | dito para pôr a primeira peça; a contagem ("30 seconds left") aparece também com três peças, na fase de mover |
| Quem escolhe a ordem | rodada 1: quem tem mais peças do programa; nas rodadas 2 e 3 o apresentador perguntou a quem **venceu a anterior**, e os dois escolheram começar |

Como foi a final: 1ª rodada, Orbit; 2ª, Seok-jin (Orbit sem movimento); 3ª, Seok-jin (Orbit com duas peças).

**A legenda não diz** (e por isso é adaptação): o que fazer com todas as peças em trilha e com duas trilhas de uma vez (vale a regra tradicional:
qualquer uma sai; sai uma só); se os dez turnos somam os dois jogadores (aqui, dez de cada um); mesmo número de peças no impasse (empate, não conta); fim do
tempo (o app joga por você). Também é nosso: limite de 50 jogadas de cada um com os dois acima de três peças, sem o qual a rodada podia não acabar.

## 4. Decisões de tela

- **Tabuleiro na madeira do Go** (`goMadeira` e `goTinta`), igual nos três temas. Nasceu no azul-esverdeado da série; o dono jogou e pediu "o mesmo tom
  amarelo do Go" (24/12/2026). Dourado some no amarelo: todo traço dourado leva contorno escuro (`_dourado`). O ponto vazio é pequeno, senão passa por
  peça preta. O logo é um retrato do tabuleiro: mudou a cor, rodar `tools/gen_logos.py`.
- **Peça do tamanho da pedra do Go 13×13** (`widgets/pedra.dart`): padrão pedido pelo dono para todos os tabuleiros.
- **O aviso do alto diz sempre o que fazer agora**; a segunda linha explica o mais urgente, nesta ordem: erro, dica, tempo esgotado, o que o rival fez,
  ajuda. A altura é fixa, para o tabuleiro não pular.
- **Botão nunca some:** apagado, o toque explica o que falta. No fim da rodada o cartão do resultado entra no lugar da fileira (com Desfazer e Nova nele),
  senão sobrava pouco tabuleiro em tela pequena. Os botões têm o nome embaixo, e o nome também é tocável.
- **Ajuda só a pedido, pela Dica.** A v0.49.0 marcava sozinha, em vermelho, onde o rival fecharia uma trilha (um escudo no alto desligava). O dono não quis:
  "Não quero essa dica em vermelho de onde colocar a peça" (24/12/2026). Não trazer de volta.
- **Voar se explica na hora** (`_oQueORivalFez`, com o avião): na primeira vez da rodada, por que o rival pode; na recusa, quantas peças você tem; e, quando
  você cai para três, que agora voa. O rastro é um arco pontilhado: reto, parecia uma jogada na diagonal. O dono não entendia "quando ocorrem nem porquê".
- **O relógio liga e desliga no meio da partida** (botão Relógio, no lugar do antigo Pausar; pedido do dono em 24/12/2026). Ligou, 90 segundos inteiros; a
  escolha fica guardada para as próximas. Na entrada ainda se escolhe como começar.
- **Quem venceu a rodada escolhe quem começa.** Quando é o rival, ele escolhe começar, como fizeram os dois na final.
- Ganhou a partida, o cartão oferece o nível de cima; perdeu, o de baixo.
- Tutorial: holofote, balão branco e uma frase por passo, como o do Equation HL. O alvo já vem aceso. Nas lições o aluno procura, e a Dica acende.

## 5. Rival

Duelos de 24/12/2026 (20 rodadas cada, metade começando): Intermediário 20 × 0 Iniciante; Avançado 20 × 0 Intermediário; Avançado contra ele mesmo, 19
empates em 20. O jogo perfeito empata, então isso é esperado. O Avançado gastou em média 50 ms por jogada nesta VPS, 289 ms na pior.

## 6. Gotchas

- `_Busca` (na IA) repete as regras sobre bits, sem criar objetos. Mudou regra no motor e não nela, o rival passa a jogar outro jogo:
  `trilha_test.dart` compara as duas em todas as posições da referência.
- O contador do impasse (`parado`) não entra na tabela de posições da busca; por isso ela é ignorada perto do limite.
- Enquanto se escolhe a peça a tirar, a jogada **ainda não foi feita** (`_fechou`): a tela mostra `semTirar`, e fechar o app ali perde só essa jogada.
- `TrilhaTabuleiro` anima quando `numero` muda. Mexeu na posição sem querer animação (desfazer), passar `anima: null`.
- Fotos das telas: `flutter test test/trilha_telas_test.dart --dart-define=PREVIA=<pasta>` grava `.rgba` crus; converter com PIL.

## 7. Pendências e ideias

- Só pt-BR.
- Leitor de tela não enxerga os pontos do tabuleiro (o mesmo vale para o Go).
- No aparelho de verdade, só o dono jogou (24/12/2026, v0.49.0, no Iniciante). As sessões conferem por testes e por fotos das telas.
