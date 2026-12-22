---
name: publicar-xadrez
description: Publica uma versão nova do Xeque-Mate (Mateflow) fechando o ciclo: checagens, versão, CI, release.sh, docs e link fixo do APK. Usar ao terminar uma melhoria aprovada ("publica", "manda o APK") ou quando o ciclo do AGENTS §4 chegar na entrega. Não usar para mudança só de documentação ou skills, para o banco de problemas (banco-de-problemas) nem para build Android local.
---

# Publicar versão — Xeque-Mate

Fonte da verdade: `AGENTS.md` §1, §3, §4, `PROTOCOLO_VPS.md`, `scripts/release.sh` e `.github/workflows/build-apk.yml`. Se divergir do AGENTS, vale o AGENTS (e conserte esta skill).

## Portão
- Política do projeto: **fechar o ciclo sem perguntar** (push → CI → `release.sh` → docs → link). Nunca parar no meio; se interromper, diga em que etapa parou. Segurar só se o usuário pediu para esperar.
- **Commit local que não é seu** (ver `git log origin/main..HEAD` e `AGENTS.md` §7): o push o leva junto e o CI publica o app com ele. Só publique se o usuário autorizou esse commit
  entrar na versão; senão pare e pergunte.
- Só documentação/skills? → commit + push, **sem** versão e sem `release.sh` (o CI só dispara em `app/**`).
- **Nunca** `flutter build` local. O **CI não roda analyze/test**: se estiver vermelho aqui, o APK sai igual — por isso a verificação local é obrigatória.

## Passos
1. **Pré-voo:** `cd /root/xadrez_mate && git pull && git status -sb`. Segredo no status (`*.jks`, `key.properties`, `google-services.json`) = **parar**. Última versão: `gh release list -L 3` e `grep '^version:' app/pubspec.yaml`.
2. **Verificar** (`free -h` antes; um por vez), em `app/`: `/root/flutter/bin/flutter analyze lib/` ("No issues found!") e `/root/flutter/bin/flutter test -j 1`.
3. **Versão:** `app/pubspec.yaml` → `version: X.Y.Z+N` (`+N` **sempre maior**; visível = minor; correção = patch). Atualizar já o "Versão atual" do `README.md` (o teste `versao_doc_test.dart` trava a igualdade).
4. **Push:** `git add <só o que é seu> && git commit -m "vX.Y.Z: …" && git push` (com a linha de atribuição do Claude). `gh run list --limit 1 --json databaseId,headSha,status` → o `headSha` tem de ser o do `git rev-parse HEAD` (já houve run atrasado de commit anterior, e o `release.sh` publica o que estiver no `ci-latest`) → `gh run watch <id> --exit-status`.
   O push não disparou o CI: `gh workflow run "Build APK" --ref main`.
   CI vermelho → `gh run view <id> --log-failed`, corrigir, nova versão.
5. **Cortar a release** (só com CI verde): `scripts/release.sh vX.Y.Z "<nota de 1 linha>"` (valida zip + assinatura v2 e cria `xadrez-mate-X.Y.Z-arm64.apk` + `xadrez-mate.apk`).
6. **Docs (depois de cortar):** 1 linha no topo de `ATUALIZACOES.md` · nota no topo de `APRENDIZADOS.md` · `AGENTS.md` §7 (trocar versão, nº de testes, commits locais e pendências; sem acumular "publicado na vX") e §2 se a lição vale daqui para a frente · se mexeu no Equation HL, `docs/equation-hl.md` · `README.md` se ainda não. Commit + push só de docs (não dispara build).

## Conferência
```bash
gh release view vX.Y.Z --json tagName,assets --jq '.tagName, [.assets[].name]'
curl -sIL -o /dev/null -w '%{http_code}\n' https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk   # 200
git status -sb   # sincronizado; nada de flutter/dart rodando
```

## Entrega
Mensagem ao usuário: versão, o link **FIXO** `https://github.com/viniciostristao1/xadrez_mate/releases/latest/download/xadrez-mate.apk` (nunca "versão X"), o **commit**, o run do Actions e 1–3 itens do que re-testar.
Enquanto o CI roda, avisar que o link atualiza em 6–7 min.

## Nunca
- Deixar mudança só local ou terminar sem enviar o link (regra do usuário, 2026-09-05).
- Dar push de `app/**` sem versão "de passagem" (dispara o CI e mexe no `ci-latest`).
- Mudar o `applicationId` ou o nome de exibição; commitar keystore/`key.properties`/`google-services.json`.
- Publicar commit de outra sessão sem o usuário saber (§7).
