"""Gera os ícones do app: o grão de café em creme sobre o marrom da paleta
A · Creme (#4, mock aprovado em 2026-11-28).

Uso (na raiz do repositório; precisa do Pillow: `pip install pillow`):

    python3 tool/icon/generate_icons.py

Sobrescreve web/favicon.png e web/icons/*.png. O desenho é feito em 4096 px
e reduzido (supersampling = bordas suaves). Adaptado do iShinyDex.
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
S = 4096
BROWN = (111, 78, 55)  # #6F4E37, a ação da paleta e o theme_color
CREAM = (243, 230, 214)  # #F3E6D6

# O desenho do mock: viewBox 48×48 mostrado em 96 px num ícone de 160.
CONTENT = 96 / 160


def cubic(p0, p1, p2, p3, steps=64):
    """Pontos de uma curva de Bézier cúbica."""
    points = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        points.append(tuple(
            u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d
            for a, b, c, d in zip(p0, p1, p2, p3)
        ))
    return points


def draw(scale=1.0, stroke=3.2):
    """Desenha o ícone em S×S.

    scale < 1 encolhe o desenho (zona segura do ícone maskable); o traço
    mais grosso (stroke) é para os tamanhos pequenos (favicon).
    """
    unit = S * CONTENT * scale / 48  # 1 unidade do viewBox, em px
    width = round(stroke * unit)
    c = S / 2

    def at(x, y):
        return (c + (x - 24) * unit, c + (y - 24) * unit)

    # O contorno do grão: a elipse (rx 12, ry 17) desenhada em pé numa
    # camada própria e girada 32°, como o `rotate(32 24 24)` do SVG.
    layer = Image.new("L", (S, S), 0)
    rx, ry = 12 * unit, 17 * unit
    ImageDraw.Draw(layer).ellipse([c - rx, c - ry, c + rx, c + ry], outline=255, width=width)
    layer = layer.rotate(-32, resample=Image.BICUBIC, center=(c, c))

    # O sulco: M17 11 c6 5 2 13 7 17 s4 7 6 10.
    groove = cubic(at(17, 11), at(23, 16), at(19, 24), at(24, 28))
    groove += cubic(at(24, 28), at(29, 32), at(28, 35), at(30, 38))[1:]
    # Traço com pontas e juntas redondas: um disco a cada ponto da curva
    # (o `line` do Pillow deixa falhas nas juntas de uma curva grossa).
    canvas = ImageDraw.Draw(layer)
    r = width / 2
    for (x0, y0), (x1, y1) in zip(groove, groove[1:]):
        for i in range(8):
            t = i / 8
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            canvas.ellipse([x - r, y - r, x + r, y + r], fill=255)
    x, y = groove[-1]
    canvas.ellipse([x - r, y - r, x + r, y + r], fill=255)

    image = Image.new("RGB", (S, S), BROWN)
    image.paste(Image.new("RGB", (S, S), CREAM), mask=layer)
    return image


def save(image, size, path):
    image.resize((size, size), Image.LANCZOS).save(ROOT / path, optimize=True)
    print(f"{path} ({size}px)")


def main():
    full = draw()
    save(full, 192, "web/icons/Icon-192.png")
    save(full, 512, "web/icons/Icon-512.png")
    # Maskable: o sistema recorta até um círculo de 80% do lado; o desenho
    # encolhe para caber nessa zona segura.
    safe = draw(scale=0.8)
    save(safe, 192, "web/icons/Icon-maskable-192.png")
    save(safe, 512, "web/icons/Icon-maskable-512.png")
    # Favicon: traço mais grosso, para o grão não sumir em 32 px.
    save(draw(stroke=4.5), 32, "web/favicon.png")


if __name__ == "__main__":
    main()
