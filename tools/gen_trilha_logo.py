#!/usr/bin/env python3
"""Desenha o logo da Trilha (app/assets/icon/trilha_logo.png), que é um retrato do tabuleiro.

Mudou a cor do tabuleiro em `app_colors.dart` (goMadeira, goTinta, trilhaOuro)? Mudar aqui e rodar de novo:
    python3 tools/gen_trilha_logo.py        # precisa do Pillow
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

MADEIRA, TINTA, OURO = (216, 168, 102), (42, 26, 8), (255, 213, 79)
LINHA = tuple(round(m + (t - m) * 0.8) for m, t in zip(MADEIRA, TINTA))
PECAS = {  # base, brilho, friso
    "branca": ((252, 249, 240), (255, 255, 255), (214, 208, 194)),
    "preta": ((40, 40, 43), (92, 92, 98), (78, 78, 84)),
}
L = 512 * 4  # desenha 4x maior e reduz
im = Image.new("RGB", (L, L), MADEIRA)


def pt(x, y):
    """Grade 5x5: dois quadrados bastam para reconhecer o jogo em 60 px."""
    return (L * (0.17 + 0.165 * x), L * (0.17 + 0.165 * y))


def risco(a, b, cor, largura):
    d = ImageDraw.Draw(im)
    e = round(L * largura)
    d.line([pt(*a), pt(*b)], fill=cor, width=e)
    for x, y in (pt(*a), pt(*b)):
        d.ellipse([x - e / 2, y - e / 2, x + e / 2, y + e / 2], fill=cor)


def mancha(caixa, cor, desfoque):
    """Sombra ou brilho: uma elipse borrada por cima."""
    camada = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(camada).ellipse(caixa, fill=cor)
    camada = camada.filter(ImageFilter.GaussianBlur(desfoque))
    im.paste(camada, (0, 0), camada)


def peca(x, y, qual):
    base, luz, friso = PECAS[qual]
    r, (cx, cy) = L * 0.098, pt(x, y)
    mancha([cx - r, cy - r * 0.8, cx + r, cy + r * 1.2], (0, 0, 0, 120), r * 0.14)
    d = ImageDraw.Draw(im)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=base)
    q = r * 0.74
    d.ellipse([cx - q, cy - q, cx + q, cy + q], outline=friso, width=round(r * 0.09))
    mancha([cx - r * 0.65, cy - r * 0.75, cx + r * 0.15, cy - r * 0.1], luz + (70,), r * 0.2)


def quadrado(i, f):
    cantos = [(i, i), (f, i), (f, f), (i, f)]
    return list(zip(cantos, cantos[1:] + cantos[:1]))


for a, b in quadrado(0, 4) + quadrado(1.15, 2.85) + [
    ((2, 0), (2, 1.15)), ((2, 2.85), (2, 4)), ((0, 2), (1.15, 2)), ((2.85, 2), (4, 2)),
]:
    risco(a, b, LINHA, 0.02)
risco((0, 0), (4, 0), TINTA, 0.066)  # a trilha fechada
risco((0, 0), (4, 0), OURO, 0.044)
for x, y, qual in [
    (0, 0, "branca"), (2, 0, "branca"), (4, 0, "branca"), (1.15, 2.85, "branca"),
    (0, 4, "preta"), (2.85, 2.85, "preta"), (4, 2, "preta"),
]:
    peca(x, y, qual)

destino = Path(__file__).resolve().parent.parent / "app/assets/icon/trilha_logo.png"
im.resize((512, 512), Image.LANCZOS).save(destino, optimize=True)
print(destino, destino.stat().st_size, "bytes")
