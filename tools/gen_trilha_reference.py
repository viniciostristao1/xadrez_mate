#!/usr/bin/env python3
"""Referência das regras da Trilha para o teste do motor do app.

Refaz as regras por outro caminho que o `app/lib/engine/trilha.dart` (conjuntos e
coordenadas, em vez de bits e tabelas) e joga partidas sorteadas. De cada posição
guardada saem todas as jogadas permitidas e o fim da rodada.

Uso: tools_venv/bin/python tools/gen_trilha_reference.py
Saída: app/test/data/trilha_reference.json (lido por test/trilha_test.dart)
"""
import json
import random
from pathlib import Path

SAIDA = Path(__file__).resolve().parent.parent / "app/test/data/trilha_reference.json"

# Três quadrados (raios 3, 2 e 1) em volta do centro da grade 7x7; 8 pontos em cada.
PONTOS = sorted(
    ((3 + r * dx, 3 + r * dy) for r in (1, 2, 3) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx, dy) != (0, 0)),
    key=lambda p: (p[1], p[0]),
)
NUMERO = {p: i for i, p in enumerate(PONTOS)}


def raio(p):
    return max(abs(p[0] - 3), abs(p[1] - 3))


def ligados(a, b):
    """Vizinhos: mesmo quadrado, a um passo do lado; ou meios de lado de quadrados seguidos."""
    (ax, ay), (bx, by) = a, b
    if raio(a) == raio(b):
        passo = raio(a)
        return abs(ax - bx) + abs(ay - by) == passo and (ax == bx or ay == by)
    meio = 3 in a and 3 in b
    return meio and abs(ax - bx) + abs(ay - by) == 1


def trio(a, b, c):
    """Três pontos seguidos na mesma reta."""
    reta = a[0] == b[0] == c[0] or a[1] == b[1] == c[1]
    return reta and ligados(a, b) and ligados(b, c)


VIZINHOS = {p: {q for q in PONTOS if ligados(p, q)} for p in PONTOS}
TRIOS = [frozenset((a, b, c)) for b in PONTOS for a in PONTOS for c in PONTOS if a < c and trio(a, b, c)]


class Rodada:
    def __init__(self):
        self.pecas = {"preto": set(), "branco": set()}
        self.mao = {"preto": 9, "branco": 9}
        self.vez = "preto"
        self.parado = 0

    @property
    def outro(self):
        return "branco" if self.vez == "preto" else "preto"

    def livres(self):
        return [p for p in PONTOS if p not in self.pecas["preto"] | self.pecas["branco"]]

    def andando(self):
        return self.mao["preto"] == self.mao["branco"] == 0

    def passos(self):
        """(de, para) sem pensar em captura."""
        if self.mao[self.vez]:
            return [(None, p) for p in self.livres()]
        minhas = self.pecas[self.vez]
        voa = self.andando() and len(minhas) == 3
        return [(de, p) for de in minhas for p in self.livres() if voa or p in VIZINHOS[de]]

    def jogadas(self):
        r = []
        dele = self.pecas[self.outro]
        presas = set().union(*[t for t in TRIOS if t <= dele])
        podem = dele - presas or dele
        for de, para in self.passos():
            depois = self.pecas[self.vez] - {de} | {para}
            if any(para in t and t <= depois for t in TRIOS):
                r += [(de, para, t) for t in podem]
            else:
                r.append((de, para, None))
        return r

    def fim(self):
        eu, ele = self.vez, self.outro
        if len(self.pecas[eu]) + self.mao[eu] < 3:
            return [ele, "duasPecas"]
        if not self.mao[eu] and not self.passos():
            return [ele, "semSaida"]
        if self.andando():
            tres = 3 in (len(self.pecas["preto"]), len(self.pecas["branco"]))
            if self.parado >= (20 if tres else 100):
                a, b = len(self.pecas["preto"]), len(self.pecas["branco"])
                return [None if a == b else "preto" if a > b else "branco", "impasse"]
        return None

    def jogar(self, jogada):
        de, para, tira = jogada
        if de is None:
            self.mao[self.vez] -= 1
        else:
            self.pecas[self.vez].discard(de)
        self.pecas[self.vez].add(para)
        if tira is not None:
            self.pecas[self.outro].discard(tira)
        self.parado = 0 if de is None or tira is not None else self.parado + 1
        self.vez = self.outro

    def aperto(self, jogada):
        """Passos que sobram para o outro depois de [jogada]."""
        r = Rodada()
        r.pecas = {c: set(ps) for c, ps in self.pecas.items()}
        r.mao, r.vez, r.parado = dict(self.mao), self.vez, self.parado
        r.jogar(jogada)
        return len(r.passos())

    def registro(self):
        n = lambda p: -1 if p is None else NUMERO[p]
        return {
            "p": sorted(map(n, self.pecas["preto"])),
            "b": sorted(map(n, self.pecas["branco"])),
            "maos": [self.mao["preto"], self.mao["branco"]],
            "vez": self.vez,
            "parado": self.parado,
            "fim": self.fim(),
            "jogadas": sorted([n(a), n(b), n(c)] for a, b, c in self.jogadas()),
        }


def main():
    assert len(PONTOS) == 24 and len(TRIOS) == 16 and sum(map(len, VIZINHOS.values())) == 64
    sorte = random.Random(2412)
    posicoes, fins = [], {}
    for partida in range(220):
        r = Rodada()
        # fechar trilha sempre que dá, ou apertar o outro, leva a fins variados
        gula, aperta = sorte.random(), partida % 2 == 0
        while r.fim() is None:
            if sorte.random() < 0.03:
                posicoes.append(r.registro())
            js = r.jogadas()
            fecham = [j for j in js if j[2] is not None]
            if aperta and r.vez == "preto" and not r.mao["preto"]:
                r.jogar(min(js, key=lambda j: (r.aperto(j), sorte.random())))
            else:
                r.jogar(sorte.choice(fecham if fecham and sorte.random() < gula else js))
        chave = r.fim()[1] + ("" if r.fim()[0] else " (empate)")
        fins[chave] = fins.get(chave, 0) + 1
        if fins[chave] <= 12:
            posicoes.append(r.registro())
    SAIDA.write_text(json.dumps(posicoes, separators=(",", ":")) + "\n")
    protegidas = sum(1 for p in posicoes if any(j[2] >= 0 for j in p["jogadas"]))
    print(f"{len(posicoes)} posições em {SAIDA.name}; fins {fins}; com captura {protegidas}")


if __name__ == "__main__":
    main()
