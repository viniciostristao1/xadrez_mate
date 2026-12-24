# Equation HL — guia do jogo (para quem mexer nele)

Terceiro logo da home (Xadrez · Go · **Equation HL** · Trilha). Jogo de contas inspirado no *Equation Hi-Lo* de **O Jogo do Diabo** (*The Devil's Plan*, Netflix). O dono quer o app **o mais parecido possível com a série**. Este arquivo reúne o que antes estava espalhado em `APRENDIZADOS.md`, `AGENTS.md` §7 e nas conversas. Conferido com o código em 2026-12-22 (v0.48.1).

## 1. Regra de ouro: o regulamento é um só

`app/assets/equacao_regras.md` — é **o arquivo que o app mostra** na tela Regras. Mudou regra → mudar, **nos cinco lugares**:
1. `app/assets/equacao_regras.md` (regulamento)
2. `app/lib/engine/equacao.dart` e `equacao_partida.dart` (motor)
3. `app/lib/screens/equacao_aprender_screen.dart` (9 lições)
4. `app/lib/screens/equacao_mao_screen.dart` (Tutorial; há teste que confere os números dele com o motor)
5. este arquivo

O regulamento separa **"regras da série"** de **"Adaptações deste app"** (seção final). Regra criada por nós **nunca** entra como regra da série.

## 2. Mapa de arquivos

Caminhos a partir de `app/lib/` (os de `test/`, a partir de `app/`).

| Arquivo | O que é |
|---|---|
| `engine/equacao.dart` | cartas, baralho de 52, conta (ordem √ → × ÷ → + −), `melhorConta`, `distancia`, `comparar`, `repartir` (quem leva o pote) |
| `engine/equacao_partida.dart` | `Partida`: fichas, apostas, fases, rival (Fácil/Difícil), `saldoDaRodada`, `historico`, `vencedorDoLado` |
| `engine/equacao_rascunho.dart` | texto do **Rascunho**: divisão casa por casa e raiz (chute e média). Só gera linhas |
| `screens/equacao_jogo_screen.dart` | a partida (mesa, apostas, montador, veredito) |
| `screens/equacao_mao_screen.dart` | **Tutorial** (23 passos, um `PassoMao` cada: `Cena`, `Foco` e cartas novas). O nome do arquivo é o antigo "mão completa"; o título na tela é "Tutorial" |
| `screens/equacao_aprender_screen.dart` | 9 lições curtas ("Aprender o Equation HL") |
| `screens/regras_screen.dart` | mostra o `.md` do regulamento (a mesma tela da Trilha) |
| `widgets/tutorial_holofote.dart` | barra das etapas e balão branco do Tutorial (comum à Trilha) |
| `widgets/equacao_cartas.dart` | `CartaEq` (baralho clássico), `CartasNaMesa`, `ContaEmCartas`, `MontadorConta` (`naMesa` = versão compacta do Tutorial) |
| `widgets/equacao_mesa.dart` | feltro, placas dos jogadores, fichas, pote, `Brilho`, `Selo` e `ReguaAlvo` |
| `widgets/equacao_rascunho.dart` | a folha pautada do Rascunho (`abrirRascunho`) |
| `test/equacao_test.dart`, `test/equacao_telas_test.dart` | motor, rascunho, telas e tutorial |

## 3. Como uma mão funciona (resumo do regulamento)

Entrada de 1 ficha → carta fechada → duas cartas abertas → 1ª rodada de apostas → 4º número → **90 s para montar as contas** → aposta final → escolha secreta do lado (Baixo / Alto / Os dois), que trava → revelação (quem não tinha conta termina agora, `Fase.completar`) → pagamento. Alvos: **1** (Baixo) e **20** (Alto). A tela mostra "Etapa i de 6"; na desistência, "Acabou na etapa i de 6". Com alguém em 0 fichas, as apostas que faltam são puladas (`semApostas`) e a tela diz o motivo. "Rodada" no app = uma mão inteira.

## 4. Decisões de regra (e de onde vêm)

**Da série** (conferidas com a transcrição do episódio, devilstable.app e três revisões do ChatGPT do dono):
- √ obrigatório, um por número; × obrigatório (descarta + ou −); ÷ nunca sai; carta especial extra é descartada.
- Empate de distância: Alto = maior número, depois a cor mais forte (Ouro > Prata > Bronze > Preto); Baixo = menor número, depois a cor mais fraca.
- Lados diferentes dividem o pote; mesmo lado, o mais perto leva tudo; "Os dois" falho dá o pote ao outro.

**Adaptações nossas** (também listadas no regulamento):
- 2 jogadores, 20 fichas cada; aumento de qualquer valor a partir de 1.
- As duas cartas do sorteio ficam fora da 1ª mão (na série, cada mão usa as 52 cartas).
- "Os dois" contra "Os dois": compara lado a lado; se cada um vence um, divide.
- Acaba quando alguém fica com 0 fichas. Fácil/Difícil só mudam a esperteza do rival; **o relógio de 90 s é igual nos dois**.

**Conferência com os episódios 10 e 11 (2026-12-22).** Fonte: legenda em inglês dos dois episódios (springfieldspringfield.co.uk, `the-devils-plan-2023`, s01e10 e s01e11), lida inteira. É só texto: as cartas mostradas e não ditas ficam de fora.
- **Confirmado pela narração (ep. 10):** baralho de 52, cores, entrada, distribuição, √ e ×, passar/apostar/desistir, limite pelo jogador com menos fichas, contas antes da aposta final, desempates, escolha secreta com marcador na mão, "Os dois", 90 s.
- **Confirmado pelo que foi jogado:** o sorteio define a ordem e **quem começa roda** a cada mão (Joon-bin, Dong-joo, Yu-min, ORBIT…), que com 2 jogadores é alternar. Quem está **sozinho num lado** leva a metade desse lado (Yu-min no Alto, Dong-joo no Baixo). "Os dois" que perde um lado entrega o pote (Seok-jin contra ORBIT, um contra um). Com alguém em 0 fichas não há apostas.
- **Mudança na rodada 25 (ep. 11):** só a ordem de **mostrar** os marcadores (antes, um a um, a partir de quem apostou por último; depois, juntos). A escolha sempre foi secreta.
- **Diferente no app:** (1) até a v0.46.0, sem conta no fim do tempo a mão estava perdida; na v0.47.0 ela segue, como na série: alguém diz que não terminou e que vai "calcular na hora", e a mão segue; pela sequência é Joon-bin (a legenda não marca quem fala), que depois monta a conta e chega a 17. É um caso só. A regra antiga veio do devilstable.app. Conta já pronta não pode ser mudada na revelação: a legenda não esclarece, e o app não abre essa opção. (2) Pote ímpar: a série descarta a ficha que sobra; com 2 jogadores o pote é sempre par, mas o motor segue a regra.
- **Provável, não provado:** lado sem disputa conta como vencido para "Os dois". Joon-bin ganhou assim com Seok-jin, ORBIT e Yu-min no Baixo, mas o pote de 5 fichas indica que Dong-joo também jogava, e a legenda não mostra o lado dela.
- **A legenda não diz:** se duas √ podem ir no mesmo número (a narração só diz que a carta √ vale para um número; o limite de uma por número vem do devilstable.app), se a divisão por zero é proibida e o que acontece em "Os dois" contra "Os dois".

## 5. Decisões de tela (pedidos do dono, não desfazer sem ele)

- Cartas **grandes**; mão inteira **sem rolar** em 360×680 (numa linha só, `FittedBox`); fonte do Tutorial ≥ 18; frases centralizadas, "• " vira item.
- **Cartas de baralho clássico** (v0.45.0): valor no canto, naipe desenhado no centro (Ouro ◆, Prata ●, Bronze ▲, Preto ■), **número nunca de ponta-cabeça**.
- **Apostas** (v0.45.0, opção C): valor grande no meio, − e + redondos, Máx; embaixo Passar/Pagar e Apostar/Aumentar; "Desistir · perde N".
- **Veredito** de cada rodada em banner grande: "Você ganhou…", "O rival ganhou…" ou "Cada um ganhou o seu lado" (nunca "empatada" quando os lados são diferentes). ✓ no lado vencido e histórico de fichas por rodada.
- Trocar entre **Conta do 1** e **Conta do 20** leva as cartas já montadas (se a outra aba estiver vazia).
- **Rascunho** (v0.46.0): botão de folha ao lado da lâmpada; só divisão e raiz; o **relógio pausa** enquanto está aberto; letra do app (não manuscrita).
- **Tutorial "Holofote na mesa"** (v0.48.0, opção A): mesa em cima, o que mudou brilha e o resto escurece, balão branco com **uma frase curta**, barra com as 6 etapas. O aluno só monta a conta do 1; a variação "com toque" (apostar e escolher o lado tocando) foi oferecida e não escolhida.
- Mockups aprovados e as alternativas descartadas: `docs/img/equation-hl/` (`botoes.png`, `cartas.png`, `rascunho.png`, `tutorial.png`).

## 6. Gotchas

- **Prévia das telas em PNG:** `flutter test test/equacao_telas_test.dart --dart-define=PREVIA=<pasta> --dart-define=FONTES=/root/flutter/bin/cache/artifacts/material_fonts`. No PNG, a fonte monoespaçada do Rascunho sai em quadrados: é a fonte de teste, não o celular.
- Sem `const` com `AppColors.x`. Fora do feltro, nada de branco fixo: no tema Colheita o fundo é claro (v0.49.0).
- `MontadorConta` das duas abas usa `GlobalKey` renovadas por rodada (a `ValueKey` zerava o montador).
- "1 fichas": usar `fichasTxt(n)`.

## 7. Pendências e ideias

- Rascunho, 2ª versão: **√√** (duas raízes no mesmo número) — pedido do dono.
- Não há partida salva (sair perde as fichas), nem dois jogadores, nem i18n (só pt-BR).
- O √√ do Rascunho só serve se o jogo aceitar duas √ no mesmo número, o que hoje ele não aceita. Confirmar antes de fazer.
- Tutorial: renomear `equacao_mao_screen.dart` para `equacao_tutorial_screen.dart` (só nome de arquivo; não feito para não mexer em rota e teste à toa).
