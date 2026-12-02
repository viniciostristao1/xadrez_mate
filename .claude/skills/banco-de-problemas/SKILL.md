---
name: banco-de-problemas
description: Mexe com segurança no banco de problemas do Xeque-Mate — tools/*.py (puzzle_gen, import_lichess/tatica/defesa, validate_db, validate_aberturas, gen_reference), app/assets/*.json e a referência do motor app/test/data/legal_moves.json — validando a árvore de cada problema, regenerando a referência do python-chess e rodando o teste do motor. Usar ao adicionar/remover/regenerar problemas, aberturas ou ao alterar o gerador. Não usar para mudança de UI ou de regras de xadrez no motor Dart (isso é código normal + analyze/test) nem para publicar (skill publicar-xadrez).
---

# Banco de problemas — Xeque-Mate

Fonte da verdade: `AGENTS.md` §1 (nunca inventar posição), §3 e `APRENDIZADOS.md`. Python do projeto: `tools_venv/bin/python` (python-chess; **não** instalar no venv de outro projeto).

## Portão
- **Nunca** escrever posição à mão nos JSON: toda posição vem de `tools/puzzle_gen.py` (por construção) ou dos importadores do Lichess (CC0, re-verificados pelo solver).
- Os JSON ficam em `app/assets/` → mexer neles é mudança de `app/**`: o push dispara o CI. Vira versão pela skill `publicar-xadrez` ou fica em commit local, dito ao usuário.
- Aberturas (`aberturas.json`): seguir `docs/aberturas-schema.md` e validar com `validate_aberturas.py`.

## Passos
1. `free -h` (ver `PROTOCOLO_VPS.md`). `cd /root/xadrez_mate`.
2. Gerar/importar com o script da área (`import_lichess.py` grava o intermediário `puzzles_lichess.json`; `puzzle_gen.py` o mescla e grava `puzzles.json`; `import_tatica.py`, `import_defesa.py`) — leia o cabeçalho do script para os argumentos.
3. Validar: `tools_venv/bin/python tools/validate_db.py` (varre todas as árvores, **só do `puzzles.json`**; Tática/Defesa são re-verificadas pelo próprio importador) e, se tocou aberturas, `tools_venv/bin/python tools/validate_aberturas.py`.
4. Regenerar a referência do motor: `tools_venv/bin/python tools/gen_reference.py`.
5. Teste do motor, em `app/`: `/root/flutter/bin/flutter test test/engine_test.dart -j 1`; depois a suíte (`flutter test -j 1`) e `flutter analyze lib/`.

## Conferência
- `validate_db.py` termina sem erro (não afirme "validado" sem ter rodado).
- `git diff --stat` mostra só `tools/`, `app/assets/*.json` e `app/test/data/legal_moves.json`; contagens novas anotadas em `AGENTS.md` §7.

## Entrega
Dizer quantos problemas entraram por categoria (antes → depois), o resultado do `validate_db.py` e do `engine_test`, e se ficou em commit local ou virou versão.

## Nunca
- Editar `puzzles*.json`/`tatica.json`/`defesa.json` à mão; pular `gen_reference.py` depois de mudar o motor ou o banco.
- Commitar `tools_venv/` ou `__pycache__/` (já no `.gitignore`).
- Alterar `app/lib/engine/chess.dart` junto com o banco no mesmo passo: separe, para saber quem quebrou o teste de referência.
