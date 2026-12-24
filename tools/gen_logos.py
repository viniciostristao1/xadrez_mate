#!/usr/bin/env python3
"""Desenha os logos de Go, Equation HL e Trilha (app/assets/icon/), os três na madeira dos tabuleiros.

As cores são as de `app/lib/theme/app_colors.dart` (goMadeira, goTinta, trilhaOuro). Mudou lá? Mudar aqui e rodar:
    python3 tools/gen_logos.py        # precisa do Pillow e da fonte DejaVu Serif
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

MADEIRA, TINTA, OURO = (216, 168, 102), (42, 26, 8), (255, 213, 79)
LINHA = tuple(round(m + (t - m) * 0.8) for m, t in zip(MADEIRA, TINTA))
AZUL, BEGE, BRANCA = (17, 30, 78), (243, 228, 195), (252, 249, 240)
L = 512 * 4  # desenha 4x maior e reduz
RAIO = 0.098  # peça e pedra do mesmo tamanho, pedido do dono
SERIFA = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
PASTA = Path(__file__).resolve().parent.parent / "app/assets/icon"


class Arte:
    def __init__(self):
        self.im = Image.new("RGB", (L, L), MADEIRA)

    @property
    def d(self):
        return ImageDraw.Draw(self.im)

    def risco(self, a, b, cor=LINHA, largura=0.02):
        e = round(L * largura)
        a, b = [(x * L, y * L) for x, y in (a, b)]
        self.d.line([a, b], fill=cor, width=e)
        for x, y in (a, b):
            self.d.ellipse([x - e / 2, y - e / 2, x + e / 2, y + e / 2], fill=cor)

    def ponto(self, x, y, r):
        self.d.ellipse([(x - r) * L, (y - r) * L, (x + r) * L, (y + r) * L], fill=TINTA)

    def camada(self, desenhar, desfoque):
        """Sombra ou brilho: um desenho borrado por cima."""
        c = Image.new("RGBA", (L, L), (0, 0, 0, 0))
        desenhar(ImageDraw.Draw(c))
        c = c.filter(ImageFilter.GaussianBlur(desfoque * L))
        self.im.paste(c, (0, 0), c)

    def _disco(self, x, y, cor):
        """A sombra e o corpo; devolve o centro e o raio em pixels."""
        r, cx, cy = L * RAIO, x * L, y * L
        self.camada(lambda d: d.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 1.2], fill=(0, 0, 0, 120)), RAIO * 0.14)
        self.d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cor)
        return cx, cy, r

    def peca(self, x, y, preta):
        """A peça da Trilha, com o friso de peça torneada."""
        base, luz, friso = ((40, 40, 43), (92, 92, 98), (78, 78, 84)) if preta else (BRANCA, (255, 255, 255), (214, 208, 194))
        cx, cy, r = self._disco(x, y, base)
        q = r * 0.74
        self.d.ellipse([cx - q, cy - q, cx + q, cy + q], outline=friso, width=round(r * 0.09))
        self.camada(lambda d: d.ellipse([cx - r * 0.65, cy - r * 0.75, cx + r * 0.15, cy - r * 0.1], fill=luz + (70,)), RAIO * 0.2)

    def pedra(self, x, y, preta):
        """A pedra do Go, lisa: a preta com um brilho, a branca escurecendo embaixo."""
        cx, cy, r = self._disco(x, y, (22, 22, 24) if preta else BRANCA)
        if preta:
            self.camada(lambda d: d.ellipse([cx - r * 0.62, cy - r * 0.7, cx + r * 0.02, cy - r * 0.2], fill=(150, 150, 158, 150)), RAIO * 0.17)
            return
        corpo, escuro = Image.new("L", (L, L), 0), Image.new("L", (L, L), 40)
        ImageDraw.Draw(corpo).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
        ImageDraw.Draw(escuro).ellipse([cx - r * 1.25, cy - r * 1.3, cx + r * 0.75, cy + r * 0.7], fill=0)
        escuro = escuro.filter(ImageFilter.GaussianBlur(r * 0.25))
        self.im.paste((120, 100, 70), (0, 0), Image.composite(escuro, Image.new("L", (L, L), 0), corpo))

    def salvar(self, nome):
        self.im.resize((512, 512), Image.LANCZOS).save(PASTA / nome, optimize=True)


def go(nome):
    """Um "ko": a branca do meio está cercada por três pretas, e falta a do ponto vazio."""
    a = Arte()
    xs, ys = [0.17, 0.39, 0.61, 0.83], [0.06, 0.28, 0.50, 0.72, 0.94]
    for v in xs:  # as linhas saem do quadro: um pedaço de um tabuleiro maior
        a.risco((v, -0.05), (v, 1.05), largura=0.014)
    for v in ys:
        a.risco((-0.05, v), (1.05, v), largura=0.014)
    a.ponto(xs[2], ys[2], 0.022)
    for x, y in ((1, 1), (0, 2), (1, 3)):
        a.pedra(xs[x], ys[y], preta=True)
    for x, y in ((2, 1), (1, 2), (3, 2), (2, 3)):
        a.pedra(xs[x], ys[y], preta=False)
    a.salvar(nome)


def equation(nome):
    """A carta da raiz, azul com bege, e os dois alvos do jogo."""
    a = Arte()
    x0, y0, x1, y1, r = 0.255, 0.06, 0.745, 0.655, 0.065
    cx = [v * L for v in (x0, y0, x1, y1)]
    a.camada(lambda d: d.rounded_rectangle([cx[0], cx[1] + 0.02 * L, cx[2], cx[3] + 0.02 * L], r * L, fill=(0, 0, 0, 130)), 0.014)
    a.d.rounded_rectangle(cx, r * L, fill=AZUL)
    f = 0.024
    a.d.rounded_rectangle([cx[0] + f * L, cx[1] + f * L, cx[2] - f * L, cx[3] - f * L], (r - f * 0.7) * L, outline=BEGE, width=round(0.009 * L))
    a.d.text((0.5 * L, 0.36 * L), "√", font=ImageFont.truetype(SERIFA, round(0.47 * L)), fill=BEGE, anchor="mm")
    n = ImageFont.truetype(SERIFA, round(0.27 * L))
    partes = [("1", n), ("÷", ImageFont.truetype(SERIFA, round(0.22 * L))), ("20", n)]
    larg = [a.d.textlength(t, font=ft) for t, ft in partes]
    vao = 0.035 * L
    x = (L - sum(larg) - 2 * vao) / 2
    for (t, ft), w in zip(partes, larg):
        a.d.text((x, 0.925 * L if t != "÷" else 0.918 * L), t, font=ft, fill=AZUL, anchor="ls")
        x += w + vao
    a.salvar(nome)


def trilha(nome):
    """Dois quadrados bastam para reconhecer o jogo em 60 px; em cima, uma trilha fechada."""
    a = Arte()

    def pt(x, y):
        return (0.17 + 0.165 * x, 0.17 + 0.165 * y)

    def quadrado(i, f):
        c = [(i, i), (f, i), (f, f), (i, f)]
        return list(zip(c, c[1:] + c[:1]))

    for p, q in quadrado(0, 4) + quadrado(1.15, 2.85) + [((2, 0), (2, 1.15)), ((2, 2.85), (2, 4)), ((0, 2), (1.15, 2)), ((2.85, 2), (4, 2))]:
        a.risco(pt(*p), pt(*q))
    a.risco(pt(0, 0), pt(4, 0), TINTA, 0.066)
    a.risco(pt(0, 0), pt(4, 0), OURO, 0.044)
    for x, y in ((0, 0), (2, 0), (4, 0), (1.15, 2.85)):
        a.peca(*pt(x, y), preta=False)
    for x, y in ((0, 4), (2.85, 2.85), (4, 2)):
        a.peca(*pt(x, y), preta=True)
    a.salvar(nome)


if __name__ == "__main__":
    go("go_logo.png")
    equation("equacao_logo.png")
    trilha("trilha_logo.png")
