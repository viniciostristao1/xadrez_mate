# Equation HL — guia do jogo (para quem mexer nele)

Terceiro logo da home (Xadrez · Go · **Equation HL**). Jogo de contas inspirado no *Equation Hi-Lo* de **O Jogo do Diabo** (*The Devil's Plan*, Netflix). O dono quer o app **o mais parecido possível com a série**. Este arquivo reúne o que antes estava espalhado em `APRENDIZADOS.md`, `AGENTS.md` §7 e nas conversas. Conferido com o código em 2026-12-22 (v0.46.0).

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
| `screens/equacao_mao_screen.dart` | **Tutorial** (15 passos). O nome do arquivo é o antigo "mão completa"; o título na tela é "Tutorial" |
| `screens/equacao_aprender_screen.dart` | 9 lições curtas ("Aprender o Equation HL") |
| `screens/equacao_regras_screen.dart` | mostra o `.md` do regulamento |
| `widgets/equacao_cartas.dart` | `CartaEq` (baralho clássico), `CartasNaMesa`, `MontadorConta` |
| `widgets/equacao_mesa.dart` | feltro, placas dos jogadores, fichas e pote |
| `widgets/equacao_rascunho.dart` | a folha pautada do Rascunho (`abrirRascunho`) |
| `test/equacao_test.dart`, `test/equacao_telas_test.dart` | motor, rascunho, telas e tutorial |

## 3. Como uma mão funciona (resumo do regulamento)

Entrada de 1 ficha → carta fechada → duas cartas abertas → 1ª rodada de apostas → 4º número → **90 s para montar as contas** → aposta final → escolha secreta do lado (Baixo / Alto / Os dois) → revelação e pagamento. Alvos: **1** (Baixo) e **20** (Alto). A tela mostra "Etapa i de 6". "Rodada" no app = uma mão inteira.

## 4. Decisões de regra (e de onde vêm)

**Da série** (conferidas com a transcrição do episódio, devilstable.app e três revisões do ChatGPT do dono):
- √ obrigatório, um por número; × obrigatório (descarta + ou −); ÷ nunca sai; carta especial extra é descartada.
- Empate de distância: Alto = maior número, depois a cor mais forte (Ouro > Prata > Bronze > Preto); Baixo = menor número, depois a cor mais fraca.
- Lados diferentes dividem o pote; mesmo lado, o mais perto leva tudo; "Os dois" falho dá o pote ao outro.

**Adaptações nossas** (também listadas no regulamento):
- 2 jogadores, 20 fichas cada; aumento de qualquer valor a partir de 1.
- Sorteio de quem começa **só antes da 1ª mão**; depois alterna. **Não confirmado em outra fonte** (a namu.wiki dá 403): veio do documento do ChatGPT.
- Lado sem ninguém disputando conta como vencido para quem está nele (e para quem vai de "Os dois"). A série tem vários jogadores; com 2 isto acontece o tempo todo. O ChatGPT avisou que a série não define; se o dono achar a partida morna, a alternativa é exigir conta "boa" para levar o lado sozinho.
- "Os dois" contra "Os dois": compara lado a lado; se cada um vence um, divide.
- Acaba quando alguém fica com 0 fichas. Fácil/Difícil só mudam a esperteza do rival; **o relógio de 90 s é igual nos dois**.
- Atenção: o ChatGPT citou "episódio 11 da 1ª temporada" para a escolha secreta com marcadores. **Não verificado por mim.**

## 5. Decisões de tela (pedidos do dono, não desfazer sem ele)

- Cartas **grandes**; mão inteira **sem rolar** em 360×680 (numa linha só, `FittedBox`); fonte do Tutorial ≥ 18; frases centralizadas, "• " vira item.
- **Cartas de baralho clássico** (v0.45.0): valor no canto, naipe desenhado no centro (Ouro ◆, Prata ●, Bronze ▲, Preto ■), **número nunca de ponta-cabeça**.
- **Apostas** (v0.45.0, opção C): valor grande no meio, − e + redondos, Máx; embaixo Passar/Pagar e Apostar/Aumentar; "Desistir · perde N".
- **Veredito** de cada rodada em banner grande: "Você ganhou…", "O rival ganhou…" ou "Cada um ganhou o seu lado" (nunca "empatada" quando os lados são diferentes). ✓ no lado vencido e histórico de fichas por rodada.
- Trocar entre **Conta do 1** e **Conta do 20** leva as cartas já montadas (se a outra aba estiver vazia).
- **Rascunho** (v0.46.0): botão de folha ao lado da lâmpada; só divisão e raiz; o **relógio pausa** enquanto está aberto; letra do app (não manuscrita).
- Mockups aprovados e as alternativas descartadas: `docs/img/equation-hl/` (`botoes.png`, `cartas.png`, `rascunho.png`).

## 6. Gotchas

- **Prévia das telas em PNG:** `flutter test test/equacao_telas_test.dart --dart-define=PREVIA=<pasta> --dart-define=FONTES=/root/flutter/bin/cache/artifacts/material_fonts`. No PNG, os blocos pretos em botões cheios e a fonte monoespaçada do Rascunho saem quadrados: é a fonte de teste, não o celular.
- Em 360 px, três logos na home só cabem com espaço de 18.
- Sem `const` com `AppColors.x`.
- `MontadorConta` das duas abas usa `GlobalKey` renovadas por rodada (a `ValueKey` zerava o montador).
- "1 fichas": usar `fichasTxt(n)`.

## 7. Pendências e ideias

- Rascunho, 2ª versão: **√√** (duas raízes no mesmo número) — pedido do dono.
- Não há partida salva (sair perde as fichas), nem dois jogadores, nem i18n (só pt-BR).
- Decidir se "lado sozinho" deve exigir conta boa (seção 4).
- Tutorial: renomear `equacao_mao_screen.dart` para `equacao_tutorial_screen.dart` (só nome de arquivo; não feito para não mexer em rota e teste à toa).
