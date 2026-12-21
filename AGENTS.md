# AGENTS.md — Xeque-Mate / Mateflow (guia único para qualquer IA)

> Este é o **único arquivo de entrada** do projeto. O antigo `INICIO.md` foi fundido aqui (§7 estado atual, §8 o projeto);
> a cópia velha está em [`docs/INICIO_ate_2026-12-02.md`](docs/INICIO_ate_2026-12-02.md) (histórico, desatualizada de propósito).
> O repositório é **self-contained**: tudo que você precisa está aqui.

## 0. Ordem de leitura e papéis dos documentos

1. **Este `AGENTS.md` inteiro** (§0 a §8).
2. [`APRENDIZADOS.md`](APRENDIZADOS.md) — gotchas técnicos; **ler antes de mexer em motor, temas, assinatura ou gerador de problemas**.
3. [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md) — como rodar `analyze`/testes sem derrubar a VPS.
4. O código da área que vai tocar (`app/lib/<área>/` ou `tools/`).

| Documento | Papel |
|---|---|
| `AGENTS.md` | regras, fluxo, estado atual (§7) e mapa do projeto (§8) |
| `CLAUDE.md` | lembrete curto carregado pelo Claude Code; aponta para cá |
| `README.md` | vitrine para o usuário (o que o app é + link do APK) |
| `APRENDIZADOS.md` | notas técnicas por versão (topo = mais recente) |
| `ATUALIZACOES.md` | changelog em linguagem do usuário (topo = mais recente) |
| `IDEIAS.md` | planos e futuro |
| `PROTOCOLO_VPS.md` | limites da VPS e ordem dos comandos |
| `docs/equation-hl.md` | **guia do Equation HL**: mapa de arquivos, regras da série x adaptações, decisões de tela, gotchas, pendências |
| `docs/` | especificações, mockups e o `INICIO` arquivado |

### Skills do projeto (`.claude/skills/`, com link em `/root/.claude/skills/`)

| Skill | Por que existe | Quando usar | Como operar | Fonte da verdade |
|---|---|---|---|---|
| `publicar-xadrez` | o fluxo de release tem 5 passos em ordem fixa (pubspec → push → CI → `release.sh` → docs → link) e já houve mudança deixada só local | ao terminar uma mudança aprovada no app ("publica", "manda o APK", "solta a versão") | seguir os passos da skill, um comando pesado por vez | `AGENTS.md` §3–§4, `scripts/release.sh`, `.github/workflows/build-apk.yml` |
| `banco-de-problemas` | um problema inventado ou um banco não revalidado invalida os testes contra o python-chess | ao mexer em `tools/*.py`, `app/assets/*.json` ou `app/test/data/legal_moves.json` | rodar validação, regenerar referência e o teste do motor, nessa ordem | `AGENTS.md` §1 e §3, `tools/validate_db.py`, `tools/gen_reference.py` |

## 1. Regras de ouro (NÃO violar)

- **Projeto isolado.** Só `/root/xadrez_mate/`. NUNCA tocar em `/root/trading*`, `/root/calistenia_app`, `/root/carlog_app`, `/root/lista_app`,
  `/root/adm-projetos`, `/root/orcamento-web` nem em outro app.
- **Nunca commitar segredos** (`*.jks`, `key.properties`, `google-services.json`, tokens). O repositório é **PÚBLICO**.
- **Nunca inventar posição de problema.** Todo problema vem de `tools/puzzle_gen.py` (verificado por construção), dos importadores do Lichess
  (`import_lichess.py`, `import_tatica.py`, `import_defesa.py`) ou de um clássico verificado pelo solver. Depois de mudar o banco: skill `banco-de-problemas`.
- **Não compilar APK localmente** (VPS fraca) — build só na nuvem (GitHub Actions). Verifique só com `analyze` + `test`.
- **Não** mexer no `applicationId` (`com.vinyapps.xadrez_mate`) nem no nome de exibição (hoje **"Mateflow"** no manifest e no `MaterialApp`).
- **Não** apagar/editar arquivos que você não criou sem necessidade. Working tree com arquivo de outra sessão: não inclua no seu commit.
- **Push em `app/**` dispara o CI** (compila e atualiza o release rolante `ci-latest`). Mudança de `app/**` sem versão nova não deve ir para o GitHub
  "de passagem": ou vira versão (skill `publicar-xadrez`) ou fica em commit local e é dito ao usuário (§7).
- **Fechar o ciclo sem perguntar** (política do projeto): depois de `analyze` + `test` verdes, subir versão, push, CI, `release.sh`, docs e enviar o
  link — só segurar se o usuário pediu para esperar ou se há commit de outra sessão que não é seu (§7).
- **Verificação segue o [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md)**; falta de memória = parar e relatar.

## 2. Convenções de código (conferidas no código)

- **Português (pt-BR)** em texto de UI e comentários. Idiomas pt/en/es via `lib/services/i18n.dart` (`I18n` + classe `S` de textos).
- **Cores só via `AppColors`** (`lib/theme/app_colors.dart`, fachada de getters sobre a paleta ativa) → por isso **nenhum `const` pode embutir
  `AppColors.x`** (ver `APRENDIZADOS.md`, v0.11.0). Cores de tabuleiro: `BoardStyle` (`lib/theme/board_style.dart`).
- **Regras de xadrez SÓ no motor** (`lib/engine/chess.dart`) — legalidade/lances nunca em widget. Motivo: `test/engine_test.dart` compara o motor com
  o python-chess (`test/data/legal_moves.json`, 1367 posições); divergência quebra.
- **Estado** sem dependência externa: `StatefulWidget` + `setState`; serviços singleton com `ValueNotifier` (`I18n`, `ThemeService`, `BoardService`,
  `RatingService`); preferências em `shared_preferences`.
- Lógica nova com **teste** (`app/test/`). Mudança de layout compacto com teste em viewport pequeno (360×640 — ver `home_test.dart`).

## 3. Verificação local (comandos exatos)

Antes: `free -h` (veja [`PROTOCOLO_VPS.md`](PROTOCOLO_VPS.md)). **Um comando por vez**, em `app/`:

```bash
cd /root/xadrez_mate/app
/root/flutter/bin/flutter analyze lib/     # esperado: "No issues found!"
/root/flutter/bin/flutter test -j 1        # esperado: "All tests passed!" (1616 em 2026-12-21, ver §7)
```

Mexeu em `tools/`, nos JSON de `app/assets/` ou na referência do motor → skill `banco-de-problemas` (usa `tools_venv/bin/python`).

Guarda de documentação: `app/test/versao_doc_test.dart` falha se o `README.md` ("Versão atual") não for a versão do `pubspec.yaml`.

## 4. Versão e release

1. `app/pubspec.yaml` → `version: X.Y.Z+N` (`+N` = versionCode, **sempre maior**; mudança visível = MINOR, correção = PATCH). Tag = `vX.Y.Z`.
2. `git push origin main` → CI (`build-apk.yml`: `flutter build apk --release --split-per-abi --dart-define=LAB=true`; **o CI não roda analyze nem test**,
   por isso eles têm que passar na VPS antes) publica o APK no release rolante `ci-latest`. Acompanhar: `gh run watch <id> --exit-status`.
3. CI verde → `scripts/release.sh vX.Y.Z "<nota de 1 linha>"` (baixa o APK arm64 de `ci-latest`, confere zip + assinatura v2, cria o release com
   `xadrez-mate-X.Y.Z-arm64.apk` + `xadrez-mate.apk` de nome fixo).
4. Docs: 1 linha no topo de `ATUALIZACOES.md` (se visível ao usuário) · "Versão atual" no `README.md` · nota em `APRENDIZADOS.md` · §7 deste arquivo.
5. **Sempre enviar o link direto do APK** (regra do usuário, 2026-09-05):
   `https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk`
   (o repositório é público, o link abre sem login; enquanto o CI roda, avisar que o link atualiza em ~5 min).

Mudança **só de documentação/skills** (arquivos na raiz, `docs/`, `.claude/`) = commit + push, **sem** versão: o CI só dispara em `app/**`.

## 5. Definition of Done

- [ ] `flutter analyze lib/` limpo e `flutter test -j 1` verde (ou "não rodei" dito ao usuário).
- [ ] Texto pt-BR; cores via `AppColors`; regras de xadrez só no motor.
- [ ] Banco de problemas intacto ou revalidado (skill `banco-de-problemas`).
- [ ] Nenhum segredo no diff; nada fora de `/root/xadrez_mate/`.
- [ ] Release feita **e** link enviado (se houve versão); 1 linha em `ATUALIZACOES.md` + nota em `APRENDIZADOS.md`.
- [ ] **Atualizar o §7 deste arquivo** (versão, contagem de testes, commits locais, pendências).
- [ ] `git status` limpo, nada de `flutter`/`dart` rodando.

## 6. Canal externo

Não se aplica (sem backend, sem contrato com outra IA/serviço). O app é offline; o único canal é o link do APK (§4).

## 7. Estado atual (conferido em 2026-12-21)

- **Versão:** `0.46.0+67` no `pubspec.yaml` = release *Latest* `v0.46.0` (2026-12-21; link fixo). Repositório PÚBLICO.
- **Equation HL (v0.39.0 → v0.46.0):** guia completo em [`docs/equation-hl.md`](docs/equation-hl.md) (leia antes de mexer). Regulamento único em `app/assets/equacao_regras.md`.
- **Publicado na v0.46.0:** **Rascunho** (botão de folha ao lado da lâmpada: divisão e raiz passo a passo; relógio pausa). `engine/equacao_rascunho.dart`, `widgets/equacao_rascunho.dart`. Pendente: √√ (2ª versão). 1616 testes verdes.
- **Publicado na v0.45.0:** cartas de baralho clássico (valor no canto, naipe desenhado no centro, nunca de ponta-cabeça) e botões de aposta com seletor no meio.
- **Publicado na v0.44.2:** trocar de aba Conta do 1/20 leva as cartas montadas.
- **Publicado na v0.44.1 / v0.44.0:** veredito da rodada ("Cada um ganhou o seu lado" quando os lados são diferentes), ✓ no lado vencido e histórico de fichas.
- **Publicado na v0.43.x / v0.42.0:** mesa de jogo (feltro, placas, fichas), mão toda sem rolar, cartas e letra maiores, "Uma mão completa" virou **Tutorial**.
- **Publicado na v0.41.1:** regulamento separa regras da série e adaptações do app.
- **Publicado na v0.41.0:** Equation HL mais fiel à série (sorteio só na 1ª mão, 90 s sempre). 1612 testes verdes.
- **Publicado na v0.40.0:** Equation HL conforme o programa (regulamento em `app/assets/equacao_regras.md`), tutorial "Uma mão completa", tela Regras, etapas da mão. 1610 testes verdes.
- **Publicado na v0.39.0:** jogo **Equation HL** (`engine/equacao*.dart`, `screens/equacao_*`, `widgets/equacao_cartas.dart`), textos só em pt-BR. **Pendências:** partida salva, dois jogadores, relógio, i18n. 1603 testes verdes.
- **Publicado na v0.38.2:** caixa do `CartaoTurno` mais compacta.
- **Publicado na v0.38.1:** `CartaoTurno` com legenda em cima e lance embaixo, fora da caixa.
- **Publicado na v0.38.0:** cabeçalho dos problemas em cartão único (`CartaoTurno`).
- **Publicado na v0.37.1:** tipografia do cabeçalho dos problemas (categoria w800, subtítulo w300).
- **Publicado na v0.37.0:** Go com Retomar partida / Nova partida e botões de nível, tabuleiro e cor (`GoPartidaService`).
- **Publicado na v0.36.0:** **Retomar partida** (uma partida salva em `PartidaService`) e tela Jogar com Retomar/Nova partida + botões de nível e cor que lembram o último jogo (substituiu as perguntas com quem → nível → cor). Ver `APRENDIZADOS.md`.
- **Publicado na v0.35.1:** removido o brilho que passava nos cartões de opção (pedido do dono; não reintroduzir).
- **Publicado na v0.35.0:** botões **Refazer lance** e **lâmpada de dica** (melhor lance do Mestre, só fora do 2P) na partida; seleção de peça em azul (`select` das paletas). Testes novos em `jogo_test.dart`.
- **Publicado na v0.34.0:** animações no app todo (`ChessBoard` stateful com deslize/captura/xeque, `widgets/celebracao.dart`, `rota_suave.dart`, `services/feedback_service.dart` com vibração e sons opcionais, `audioplayers`, `assets/sons/`). Teste novo `animacoes_tabuleiro_test.dart`. Detalhes e o que ficou de fora em `APRENDIZADOS.md`.
- **Publicado na v0.33.0:** em **Aberturas** saiu a opção **Fundamentos** (a pergunta "O que você quer estudar?" foi junto, pois ficaria com uma opção só): a tela começa em "Qual tipo de abertura?" (`aberturas_home_screen.dart`). `aberturas_fundamentos_screen.dart` foi removido.
- **Publicado na v0.32.0:** as **aberturas** não rolam mais: cada etapa é uma tela (a "O que é?" e "Armadilhas" não juntam etapas), o tabuleiro ocupa o espaço que sobra (`abertura_lesson_screen.dart`, sem `SingleChildScrollView`), a troca é animada, e **Fundamentos** é paginado (6 páginas). Teste `aberturas_layout_test.dart` garante que toda etapa cabe em 360×680 (altura mínima suportada). Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.31.0:** na home, os cartões de **Xadrez** e de **Go** têm o tamanho e a animação do "Aprender o Go" (`OpcaoGrande` de `widgets/perguntas_animadas.dart`): entram escalonados ao trocar de logo e pulsam ao toque antes de abrir. Voltar da 1ª tela do Go aberto pela home fecha o caminho e volta à home (antes reabria a pergunta de modo, com a ordem e o tamanho antigos). Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.30.0:** no jogo livre contra o rival há **3 níveis** (Iniciante = o rival antigo; Intermediário e Avançado escolhem o lance que mais aumenta a vantagem na contagem, `engine/go_ia.dart`); o tutorial ganhou **3 lições de táticas** (`fugir`, `ligar`, `ataque_duplo`), totalizando 14. Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.29.4:** no modo Go, **Jogar livre** fica acima de **Aprender o Go**; na partida, **Passar / Desfazer / Nova partida** são só ícones (nome na dica), numa linha (`go_jogo_screen.dart`).
- **Publicado na v0.29.3:** botões das lições (36 px) e da partida 9×9 (42 px) menores, medidos com `tester.getSize`; 13×13 e 19×19 inalterados (`BotoesGo(altura:)` em `widgets/go_botoes.dart`). A v0.29.2 afirmava uma redução que não existia; corrigido em `APRENDIZADOS.md`.
- **Publicado na v0.29.2:** botões das telas do Go **mais baixos** (`widgets/go_botoes.dart`, `BotoesGo`, sobre o tema do app, que não mudou); o tabuleiro volta ao tamanho da v0.28.0 (a mudança da v0.29.1 foi revertida). Detalhes em `APRENDIZADOS.md`.
- **Verificação:** `flutter analyze lib/` → "No issues found!"; `flutter test -j 1` → **1616 testes** verdes (2026-12-21).
- **Publicado na v0.29.1:** tabuleiros **menores que 13×13** (5×5 das lições e 9×9 da partida livre) usam as mesmas casas do 13×13 em vez de ocupar a largura toda; 13×13 e 19×19 não mudaram (`widgets/go_tabuleiro.dart`, `_tamanhoReferencia`). Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.29.0:** a home tem **dois logos clicáveis** (Xadrez e Go, com a arte nova em `assets/icon/go_logo.jpg`) no lugar do seletor; a partida livre mostra o **placar sempre visível** (sem botão Contagem) e os botões logo abaixo do tabuleiro; a lição tem uma **seta "Anterior"** que volta um passo refazendo o tabuleiro. Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.28.0:** **Go** com **11 lições** (novas: Grupos, Capturar um grupo, Olhos e grupo vivo, Quando acaba); botão **Contagem** na partida livre (placar provisório com território marcado) e cartão final detalhado; **seletor Xadrez | Go** ao lado do logo na home (o card Go saiu da lista); conserto das pedras da borda no tabuleiro (margem = meio espaçamento). **Pendência conhecida:** não há marcação de pedras mortas na contagem (a lição "Quando acaba" avisa). Detalhes em `APRENDIZADOS.md`.
- **Publicado na v0.27.0:** **Go (jogo chinês)** no app, com motor em `engine/go.dart` (regras só ali), rival em `engine/go_ia.dart`, lições em `data/go_licoes.dart`, textos só em pt-BR.
- **Mudança no guarda de layout:** `home_test` não exige mais que TODOS os cards caibam em 360×640. As 5 categorias de xadrez (Jogar…Aberturas) continuam cabendo sem rolar; o seletor Go fica na mesma linha do logo.
- **Publicado na v0.26.0:** **5 níveis do rival** no modo Jogar (Monkey nunca captura, Amador, Iniciante, Intermediário, Mestre) e **conserto do sorteio do rival** (Amador/Intermediário ficaram mais fortes que o antigo Fácil/Médio). Detalhes em `APRENDIZADOS.md`. Nenhum commit local pendente.
- **Publicado na v0.25.0:** **Tática, Defesa e Aberturas** em perguntas animadas (uma por vez), com o componente genérico `widgets/tema_nivel_screen.dart` (Mates, Tática e Defesa) e fluxo próprio em Aberturas. Todas as telas de entrada (Jogar, Mates, Tática, Defesa, Aberturas) seguem agora o mesmo formato. Nenhum commit local pendente.
- **Publicado na v0.24.0:** tela **Mates** em perguntas animadas (mate → dificuldade), componentes compartilhados `widgets/perguntas_animadas.dart` (+ mixin `PerguntasComPulso`), e **casinha/engrenagem** na tela da partida. Detalhes em `APRENDIZADOS.md`. Nenhum commit local pendente.
- **Publicado na v0.23.0:** tela **Jogar** reescrita como perguntas animadas, uma por vez (com quem → nível → cor; a cor inicia; "Treino de precisão" removido da tela). Detalhes em `APRENDIZADOS.md` (2026-12-04). Nenhum commit local pendente.
- **Publicado na v0.22.0:** o T002 (opções do modo Dois jogadores dentro da partida, de outra sessão) e o guarda `app/test/versao_doc_test.dart` (README "Versão atual" = pubspec). Nenhum commit local pendente.
- **Banco** (contagem nos JSON de `app/assets/`): `puzzles.json` 750 mates (630 do Lichess + 120 gerados; `puzzles_lichess.json` é o intermediário que `puzzle_gen.py` mescla — o app só lê o `puzzles.json`), `tatica.json` 252, `defesa.json` 417,
  `aberturas.json` 12 aberturas. Referência do motor: 1367 posições.
- **CI:** só compila e publica; não roda analyze/test. Último release feito com `scripts/release.sh`.
- `tools_venv/bin/python tools/validate_db.py` → "Validação OK: 750 problemas, todas as linhas verificadas" (cobre só `puzzles.json`).
- **Não conferi:** `validate_aberturas.py`; Tática/Defesa fora do importador.
- Documentos aqui descritos estavam desatualizados antes de 2026-12-02 (INICIO dizia v0.9.0; README dizia 318 problemas/969 testes).

## 8. O projeto (referência)

App **Flutter** (Android, marca VinyApps) de treino de xadrez. Pacote `com.vinyapps.xadrez_mate`; nome de exibição "Mateflow"; Flutter 3.44.7 / Dart 3.12.2
em `/root/flutter`. Offline, sem backend.

**Seções do app** (a `home_screen` tem três logos — **Xadrez**, **Go** e **Equation HL** — e, no Xadrez, os cartões **Jogar**, **Mates**, **Tática**, **Defesa**; `main.dart` abre também **Aberturas**). **Go** e **Equation HL** são jogos próprios, com motor e telas separados:
**Go** (`engine/go.dart`, `go_ia.dart`, lições em `data/go_licoes.dart`, telas `go_*`) e **Equation HL** (`engine/equacao*.dart`, telas `equacao_*`; guia em `docs/equation-hl.md`), além de **Mates** (mate em 1/2/3 + mate aleatório, níveis Fácil/Médio/Difícil, rating Elo, gráfico de evolução, sessão), **Tática**, **Defesa**,
**Aberturas** (lições a partir de `aberturas.json`) e **Jogar** (partida contra a IA ou **Dois jogadores**).
Engrenagem: idioma pt/en/es, estilo de peças (`assets/pieces/`: merida, cburnett, leipzig), tema (6 paletas em `AppPalette.all`, padrão `azulRoyal`)
e tabuleiro (do tema / Lichess).

**Princípios:** lance exato (qualquer desvio é erro na hora, volta ao último lance certo) · regras de xadrez puras no motor · nenhuma posição inventada ·
poucos toques e feedback instantâneo.

**Mapa de `app/lib/`** (conferido em 2026-12-02):
- `engine/` — `go.dart`/`go_ia.dart` (Go), `equacao.dart`/`equacao_partida.dart`/`equacao_rascunho.dart` (Equation HL), `chess.dart` (motor: FEN, lances legais, xeque/mate/afogado, roque, en passant, promoção, SAN; sem Flutter), `ai.dart` (IA do modo Jogar),
  `abertura_engine.dart`.
- `models/` — `puzzle.dart`, `tatica_puzzle.dart`, `abertura.dart`. `data/` — `puzzle_db.dart`, `tatica_db.dart`, `defesa_db.dart`, `aberturas_db.dart`.
- `screens/` — `home_screen`, `mates_home_screen`, `puzzle_screen`, `tatica_home_screen`, `tatica_screen`, `defesa_home_screen`, `aberturas_home_screen`,
  `aberturas_fundamentos_screen`, `abertura_lesson_screen`, `jogar_home_screen`, `jogo_screen`.
- `widgets/` — `chess_board`, `piece_icon`, `rating_chart`, `opcoes_2p` (opções do modo Dois jogadores, desde a v0.22.0).
- `services/` — `i18n`, `theme_service`, `board_service`, `rating_service`. `theme/` — `app_colors`, `app_theme`, `board_style`.

**Banco de problemas** (`tools/`, Python com `tools_venv/`, python-chess): `puzzle_gen.py` (gera por construção + busca exaustiva), `import_lichess.py`,
`import_tatica.py`, `import_defesa.py` (Lichess CC0, re-verificados), `validate_db.py` (varre a árvore de cada problema), `validate_aberturas.py`,
`gen_reference.py` (referência de lances legais para o teste do motor).

**Testes** (`app/test/`, 25 arquivos; abaixo os de xadrez; os de Go são `go_*_test`, os de Equation HL `equacao_test` e `equacao_telas_test`): `engine_test` (motor × python-chess), `puzzle_flow_test`, `home_test`, `mates_home_test`, `jogo_test`, `jogo_2p_test`,
`ai_test`, `rating_test`, `i18n_test`, `theme_test`, `board_style_test`, `tatica_test`, `app_bootstrap_test`, `versao_doc_test` (guarda de versão).

**Rating:** Elo inicial 1000 (K=24); tempo-alvo mate1 10 s, mate2 25 s, mate3 60 s; erro −20% cada, dica −40% cada; mate aleatório ×1,3 (`rating_service.dart`).

**Assinatura:** keystore de upload fixa (`app/android/app/upload-keystore.jks` + `key.properties`, ambos fora do git; backup nos secrets
`KEYSTORE_BASE64`/`KEYSTORE_PASSWORD`). Sem ela não dá para atualizar o app por cima (`APRENDIZADOS.md`, v0.4.0).

**Docs de apoio em `docs/`:** `equation-hl.md` (+ mockups em `img/equation-hl/`), `aberturas-spec-v2.md`, `aberturas-schema.md`, `aberturas-mvp.json`, `layouts-sugestao-tabuleiro-banner.md`, mockups HTML/PNG.

Links: página `https://github.com/viniciostristao1/xadrez_mate/releases/latest` · APK direto no §4.
