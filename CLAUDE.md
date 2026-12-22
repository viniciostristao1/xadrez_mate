# CLAUDE.md — Xeque-Mate / Mateflow

Carregado automaticamente em toda sessão do Claude Code neste repo. Curto de propósito: as regras vivem em `AGENTS.md`
(não duplique aqui).

1. **Ler o `AGENTS.md` inteiro (§0 a §8) antes de agir** — único arquivo de entrada (regras, fluxo de release §4, estado atual §7).
2. **Ao abrir a sessão:** `git pull`, `git status -sb` (há commit local não publicado? ver §7) e as ~5 entradas do topo do `APRENDIZADOS.md`. Vai mexer no Equation HL: `docs/equation-hl.md`.
3. **Use as skills do projeto** (`.claude/skills/`): `publicar-xadrez` e `banco-de-problemas`.
4. **Fechar o ciclo sem perguntar** (versão → push → CI → `scripts/release.sh` → docs → link do APK); nunca deixar mudança só local.
   Exceção: não dê push em commit que não é seu (§7).
5. **Verificação = `PROTOCOLO_VPS.md`:** `analyze lib/` + `test -j 1`, um por vez; APK **só pelo CI**.
6. **Nunca inventar posição de problema** (só `tools/` + `validate_db.py`); regras de jogo só em `app/lib/engine/`, nunca em widget.
7. Repo **PÚBLICO**: nenhum segredo (`*.jks`, `key.properties`, `google-services.json`); não mudar `applicationId`.
