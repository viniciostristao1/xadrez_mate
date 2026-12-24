# AGENTS.md — Xeque-Mate / Mateflow (guia único para qualquer IA)

> Este é o **único arquivo de entrada** do projeto. O antigo `INICIO.md` foi fundido aqui em 2026-12-02 (§7 estado atual, §8 o projeto);
> a cópia velha está em [`docs/INICIO_ate_2026-12-02.md`](docs/INICIO_ate_2026-12-02.md) (histórico, desatualizada de propósito).

## 0. Ordem de leitura e papéis dos documentos

1. **Este `AGENTS.md` inteiro** (§0 a §8).
2. As ~5 entradas do topo do [`APRENDIZADOS.md`](APRENDIZADOS.md). Em área antiga (motor, temas, assinatura, Go, banco), procurar também em
   [`docs/aprendizados/v0.1_a_v0.38.md`](docs/aprendizados/v0.1_a_v0.38.md).
3. [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md) — como rodar `analyze`/testes sem derrubar a VPS.
4. Vai mexer no Equation HL: [`docs/equation-hl.md`](docs/equation-hl.md). Na Trilha: [`docs/trilha.md`](docs/trilha.md).
5. O código da área que vai tocar (`app/lib/<área>/` ou `tools/`).

| Documento | Papel |
|---|---|
| `AGENTS.md` | regras, fluxo, estado atual (§7) e referência do projeto (§8) |
| `CLAUDE.md` | carregado pelo Claude Code; importa este arquivo com `@AGENTS.md` (por isso ele fica curto) e lembra o que mais se esquece |
| `README.md` | vitrine para o usuário (o que o app é + link do APK) |
| `APRENDIZADOS.md` | diário técnico (topo = mais recente); o antigo fica em `docs/aprendizados/` |
| `ATUALIZACOES.md` | changelog em linguagem do usuário, uma entrada por versão. **É o histórico de versões**; o §7 só diz o estado de hoje |
| `IDEIAS.md` | planos e futuro (só o que ainda não foi feito) |
| `PROTOCOLO_VPS.md` | limites da VPS e ordem dos comandos |
| `docs/equation-hl.md`, `docs/trilha.md` | guia de cada jogo da série: arquivos, regras da série x adaptações, decisões de tela, pendências |
| `docs/` | especificações, mockups, diário antigo e o `INICIO` arquivado |

### Skills do projeto (`.claude/skills/`, com link em `/root/.claude/skills/`)

| Skill | Por que existe | Quando usar | Como operar | Fonte da verdade |
|---|---|---|---|---|
| [`publicar-xadrez`](.claude/skills/publicar-xadrez/SKILL.md) | o release tem ordem fixa (versão → push → CI → `release.sh` → docs → link) e já houve mudança deixada só local | ao terminar uma mudança aprovada no app ("publica", "manda o APK", "solta a versão") | seguir os passos da skill, um comando pesado por vez | `AGENTS.md` §3–§4, `scripts/release.sh`, `.github/workflows/build-apk.yml` |
| [`banco-de-problemas`](.claude/skills/banco-de-problemas/SKILL.md) | um problema inventado ou um banco não revalidado invalida os testes contra o python-chess | ao mexer em `tools/*.py`, `app/assets/*.json` ou `app/test/data/legal_moves.json` | rodar validação, regenerar referência e o teste do motor, nessa ordem | `AGENTS.md` §1 e §3, `tools/validate_db.py`, `tools/gen_reference.py` |

## 1. Regras de ouro

- **Projeto isolado:** trabalhar só em `/root/xadrez_mate/`. Nunca tocar em `/root/trading*` (robô com dinheiro real) nem nas pastas dos outros apps,
  que têm regras próprias.
- **Nunca commitar segredos** (`*.jks`, `key.properties`, `google-services.json`, tokens): o repositório é **público**.
- **Nunca inventar posição de problema**, porque uma posição errada ensina errado e o usuário não tem como perceber. Todo problema vem de
  `tools/puzzle_gen.py` (verificado por construção), dos importadores do Lichess (`import_lichess.py`, `import_tatica.py`, `import_defesa.py`) ou de um
  clássico verificado pelo solver. Depois de mudar o banco: skill `banco-de-problemas`.
- **APK só na nuvem** (GitHub Actions): compilar na VPS esgota a memória que ela divide com o robô. Aqui, só `analyze` e `test`, pelo
  [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md); faltou memória, parar e relatar.
- **Não mudar o `applicationId`** (`com.vinyapps.xadrez_mate`): o Android trataria como outro app e o usuário perderia o progresso. O nome de exibição
  ("Mateflow", no manifest e no `MaterialApp`) também fica.
- **Arquivo de outra sessão** no working tree: não incluir no commit nem apagar. `git add` com os caminhos.
- **Push em `app/**` dispara o CI** (compila e atualiza o release rolante `ci-latest`). Mudança de `app/**` sem versão nova não vai para o GitHub
  "de passagem": ou vira versão (skill `publicar-xadrez`) ou fica em commit local e é dito ao usuário (§7).
- **Fechar o ciclo sem perguntar** (decisão do dono): com `analyze` e `test` verdes, subir versão, push, CI, `release.sh`, docs e enviar o link. Segurar
  só se o dono pediu para esperar ou se há commit de outra sessão (§7).
- **Layout novo ou redesenho:** mostrar imagens (PNG) e esperar a escolha do dono antes de implementar.

## 2. Convenções e armadilhas que valem hoje

**Convenções**
- **Português (pt-BR)** em texto de UI e comentários. O xadrez tem pt/en/es via `lib/services/i18n.dart` (`I18n` + classe `S`); **Go, Equation HL,
  Trilha e o conteúdo de Aberturas são só pt-BR**.
- **Cores só via `AppColors`** (`lib/theme/app_colors.dart`, getters sobre a paleta ativa); por isso **nenhum `const` pode embutir `AppColors.x`**.
  Cores de tabuleiro: `BoardStyle` (`lib/theme/board_style.dart`). O **Colheita é claro**: nada de `Colors.white`/`black` fixo fora das mesas desenhadas
  (feltro, madeira, Trilha); letra sobre o destaque é `AppColors.onAccent`. Tela nova se confere nos três temas.
- **Regras de jogo só no motor**, nunca em widget: xadrez em `engine/chess.dart` (comparado com o python-chess em `test/engine_test.dart`), Go em
  `engine/go.dart`, Equation HL em `engine/equacao*.dart`, Trilha em `engine/trilha*.dart` (comparada com `tools/gen_trilha_reference.py`).
- **Estado** sem dependência externa: `StatefulWidget` + `setState`; serviços singleton com `ValueNotifier`; preferências em `shared_preferences`.
  Não renomear chave de preferência já publicada: o usuário perde o que estava salvo.
- Lógica nova com **teste** (`app/test/`).

**Tamanho de tela**
- Home: em 360×640 o 5º cartão do xadrez (Aberturas) **rola**; o `home_test` confere que ele é alcançável. Os quatro logos dividem a linha em partes
  iguais (`Expanded`), com o nome em `FittedBox`.
- Aberturas e Equation HL: tudo cabe **sem rolar em 360×680**, a altura mínima suportada (`aberturas_layout_test`, `equacao_telas_test`).
- Em coluna sem rolagem, só o tabuleiro é `Expanded`: com dois filhos flexíveis a sobra se divide ao meio e se perde.
- Tamanho de botão ou componente se mede com `tester.getSize` antes de dizer que mudou (a v0.29.2 anunciou uma redução que não existia).
  `ButtonStyle.merge` não vence o `minimumSize` do tema; usar `styleFrom`.
- **Pedra e peça: um tamanho só**, o do Go 13×13 (`widgets/pedra.dart`), no 9×9, nas lições e na Trilha; no 19×19, o que couber. O tabuleiro continua na
  largura toda. Quando o dono diz "botão" de um tabuleiro, é a **pedra**.

**Animação e testes**
- Sem animação infinita (`repeat()` sem `count`) e sem `Timer` para avançar tela: o `pumpAndSettle` dos testes trava ou volta cedo.
- Botão fora da área visível: `tester.ensureVisible` antes do `tap`, que erra sem falhar.
- Trocar só o parâmetro do widget no mesmo `pumpWidget` reaproveita o `State`; dar `key: ValueKey(...)`.
- `app_bootstrap_test` procura o texto `Problema `: a legenda do `CartaoTurno` não vai em maiúsculas.
- Prévia em PNG: esperar a imagem decodificar com `tester.runAsync`; letra em quadradinho é a fonte de teste, não defeito.

**Código que engana**
- O pai muda o `Board` **no mesmo objeto**; o `ChessBoard` guarda uma foto das casas para saber o que animar.
- IA do modo Jogar (`engine/ai.dart`): sorteio com margem precisa de nota exata (janela cheia); nota de busca com poda faz o rival perder peças de graça.
- `_icones` em `go_home_screen.dart` é **por posição**: inserir lição de Go no meio exige inserir o ícone junto.
- No Go, posição na tela usa a mesma conta do `_Geo` (`widgets/go_tabuleiro.dart`: margem = meio espaçamento), inclusive nos testes.

**Decisões do dono, para não desfazer**
- Sem brilho/shimmer nos cartões de opção (v0.35.1).
- Entrada em perguntas animadas, uma por vez; Jogar acima de Aprender, e sempre com o nome "Jogar" (o Go dizia "Jogar livre").
- **Só três temas** (24/12/2026): Escuro Premium (o dele, padrão), Colheita e Noite. Quem usava outro cai no parecido (`AppPalette.byId`).
- **Logos do Go, do Equation HL e da Trilha no mesmo padrão** (24/12/2026): fundo na madeira dos tabuleiros, pedra e peça do mesmo tamanho, carta azul-escura
  com a raiz bege. Saem de `tools/gen_logos.py`.
- Equation HL: lista própria em [`docs/equation-hl.md`](docs/equation-hl.md) §5. Trilha: [`docs/trilha.md`](docs/trilha.md) §4.

## 3. Verificação local (comandos exatos)

Antes: `free -h` (veja [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md)). **Um comando por vez**, em `app/`:

```bash
cd /root/xadrez_mate/app
/root/flutter/bin/flutter analyze lib/     # esperado: "No issues found!"
/root/flutter/bin/flutter test -j 1        # esperado: "All tests passed!" (número de testes no §7; leva de 3 a 5 min)
```

Mexeu em `tools/`, nos JSON de `app/assets/` ou na referência do motor → skill `banco-de-problemas` (usa `tools_venv/bin/python`).

Guarda de documentação: `app/test/versao_doc_test.dart` falha se o `README.md` ("Versão atual") não for a versão do `pubspec.yaml`.

## 4. Versão e release

1. `app/pubspec.yaml` → `version: X.Y.Z+N` (`+N` = versionCode, **sempre maior**; mudança visível = MINOR, correção = PATCH). Tag = `vX.Y.Z`.
   No mesmo commit, "Versão atual" no `README.md`: o `versao_doc_test` compara os dois.
2. `git push origin main` → CI (`build-apk.yml`: `flutter build apk --release --split-per-abi`) publica o APK no release rolante `ci-latest`.
   **O CI não roda analyze nem test**: eles têm que passar na VPS antes. Acompanhar: `gh run watch <id> --exit-status`.
3. CI verde **no commit que acabou de subir** (conferir o `headSha`; já houve run atrasado de commit anterior) →
   `scripts/release.sh vX.Y.Z "<nota de 1 linha>"`: baixa o APK arm64 de `ci-latest`, confere zip + assinatura v2 e cria o release com
   `xadrez-mate-X.Y.Z-arm64.apk` + `xadrez-mate.apk` (nome fixo).
4. Docs: 1 linha no topo de `ATUALIZACOES.md` · nota em `APRENDIZADOS.md` · §7 deste arquivo (e §2, se a lição vale daqui para a frente).
5. **Sempre enviar o link direto do APK** (regra do dono):
   `https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk`
   (abre sem login; o CI leva 6–7 min, avisar enquanto roda).

Mudança **só de documentação/skills** (raiz, `docs/`, `.claude/`, `scripts/`) = commit + push, **sem** versão: o CI só dispara em `app/**` e no próprio
`build-apk.yml`.

## 5. Definition of Done

- [ ] `flutter analyze lib/` limpo e `flutter test -j 1` verde (ou "não rodei" dito ao usuário).
- [ ] Texto pt-BR; cores via `AppColors`; regras de jogo só no motor.
- [ ] Banco de problemas intacto ou revalidado (skill `banco-de-problemas`).
- [ ] Nenhum segredo no diff; nada fora de `/root/xadrez_mate/`.
- [ ] Release feita **e** link enviado (se houve versão); 1 linha em `ATUALIZACOES.md` + nota em `APRENDIZADOS.md`.
- [ ] §7 **reescrito com o estado de hoje** (versão, testes, commits locais, pendências), sem acumular "publicado na vX"; lição que vale para a frente no §2.
- [ ] Mudou regra ou tela do Equation HL ou da Trilha: `docs/equation-hl.md` ou `docs/trilha.md` em dia.
- [ ] `git status` limpo, nada de `flutter`/`dart` rodando.

## 6. Canal externo

Não se aplica (sem backend, sem contrato com outra IA/serviço). O app é offline; o único canal é o link do APK (§4).

## 7. Estado atual (conferido em 2026-12-24)

- **Versão:** `0.52.0+75` no `pubspec.yaml` = release *Latest* `v0.52.0` (2026-12-24), feita do último commit de `app/` (`7aa8bdc`, CI verde).
  Histórico de versões: [`ATUALIZACOES.md`](ATUALIZACOES.md).
- **Verificação:** `flutter analyze lib/` limpo e **1713 testes** verdes em 2026-12-24.
- **Commits locais pendentes:** nenhum.
- **Banco** (contado nos JSON em 2026-12-22): `puzzles.json` 750 mates (630 do Lichess + 120 gerados; `puzzles_lichess.json` é o intermediário que o
  `puzzle_gen.py` mescla, o app só lê o `puzzles.json`), `tatica.json` 252, `defesa.json` 417, `aberturas.json` 12. Referência do motor: 1367 posições.
  `validate_db.py` (só `puzzles.json`) e `validate_aberturas.py` rodados em 2026-12-22, os dois OK. Tática e Defesa são verificadas só pelo importador.
- **Pendências conhecidas**
  - Equation HL: √√ no Rascunho (pedido do dono, mas o jogo só aceita uma √ por número: decidir antes), partida salva, dois jogadores, en/es. Lista em [`docs/equation-hl.md`](docs/equation-hl.md) §7.
  - Go: não há marcação de pedras mortas na contagem (a lição "Quando acaba" avisa); en/es.
  - Trilha: só pt-BR. O dono joga no aparelho dele desde 24/12/2026; o que pediu está feito. Falta ele dizer se a explicação do voo ficou clara. Lista em
    [`docs/trilha.md`](docs/trilha.md) §7.
  - Xadrez: empate por repetição tripla não é detectado no modo Jogar.
  - Sons do tabuleiro (v0.34.0): nenhuma sessão registrou tê-los ouvido num aparelho.

## 8. O projeto (referência)

App **Flutter** (Android, marca VinyApps) para treinar xadrez, com três outros jogos: Go, Equation HL e Trilha. Pacote `com.vinyapps.xadrez_mate`; nome de exibição
"Mateflow"; Flutter 3.44.7 / Dart 3.12.2 em `/root/flutter` (a mesma versão do CI). Offline, sem backend.

**Home:** quatro logos clicáveis trocam os cartões; o app abre no último usado (`home_jogo`).
- **Xadrez:** **Jogar** (contra o rival em 5 níveis, do Monkey ao Mestre, ou Dois jogadores; uma partida salva para retomar, refazer lance e dica),
  **Mates** (1/2/3 lances e aleatório, Fácil/Médio/Difícil, rating e evolução), **Tática**, **Defesa** e **Aberturas** (12, de `aberturas.json`).
- **Go:** jogar (9×9, 13×13, 19×19; rival em 3 níveis ou dois jogadores; partida salva) e 14 lições.
- **Equation HL:** jogar, Tutorial, 9 lições e Regras. Guia em [`docs/equation-hl.md`](docs/equation-hl.md).
- **Trilha:** jogar (rival em 3 níveis ou dois jogadores; melhor de três, 90 s por jogada, dica com o motivo, partida salva), Tutorial, 14 lições e
  Regras. Guia em [`docs/trilha.md`](docs/trilha.md).

Engrenagem: idioma, estilo de peças (`assets/pieces/`: merida, cburnett, leipzig), tema (3 paletas em `AppPalette.all`, padrão `escuroPremium`), tabuleiro
(do tema / Lichess), vibração e sons (sons desligados por padrão).

**Princípios:** lance exato (qualquer desvio é erro na hora e volta ao último lance certo) · regras puras no motor · nenhuma posição inventada ·
poucos toques e retorno imediato.

**Onde as peças se juntam** (o resto o código mostra): `main.dart` faz a navegação com `navigatorKey`, porque o contexto dele fica acima do `Navigator`;
`widgets/perguntas_animadas.dart` e `widgets/tema_nivel_screen.dart` são a base de todas as telas de entrada; `PartidaService` (xadrez) e
`GoPartidaService` e `TrilhaPartidaService` guardam uma partida cada; `widgets/tutorial_holofote.dart` e `screens/regras_screen.dart` servem ao Equation HL
e à Trilha; `widgets/botao_redondo.dart` é o botão das telas de jogo.

**Banco de problemas** (`tools/`, Python em `tools_venv/`, python-chess): `puzzle_gen.py` (gera por construção + busca exaustiva), `import_lichess.py`,
`import_tatica.py`, `import_defesa.py` (Lichess CC0, re-verificados), `validate_db.py` (varre a árvore de cada problema), `validate_aberturas.py`,
`gen_reference.py` (referência de lances legais para o teste do motor).

**Rating:** Elo inicial 1000 (K=24); tempo-alvo mate1 10 s, mate2 25 s, mate3 60 s, tática 30 s; erro −20% cada, dica −40% cada; mate aleatório ×1,3
(`rating_service.dart`).

**Assinatura:** keystore de upload fixa (`app/android/app/upload-keystore.jks` + `key.properties`, ambos fora do git; backup nos secrets
`KEYSTORE_BASE64`/`KEYSTORE_PASSWORD`). Sem ela não dá para atualizar o app por cima (diário antigo, v0.4.0).

**Docs de apoio em `docs/`:** `equation-hl.md` (+ mockups em `img/equation-hl/`), `aberturas-spec-v2.md` (congelada em 2026-08; a parte "Fundamentos" saiu do
app na v0.33.0), `aberturas-schema.md`, `aberturas-mvp.json`, `layouts-sugestao-tabuleiro-banner.md` e mockups HTML/PNG antigos.
