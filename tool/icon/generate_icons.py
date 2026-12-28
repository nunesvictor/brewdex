"""Gera os ícones do app: a opção A da v1.0.1 (#170). O aro duplo dos
carimbos em creme e o grão na cor da crema, com o sulco na tinta, sobre a
tinta.

O app instalado no iPhone (.ipa, #192) usa a versão clara: fundo creme, aros
na tinta e o sulco no creme. Assim não se confunde com o atalho do Pages na
Tela de Início, como no iShinyDex (frontend#471).

Uso (na raiz do repositório; precisa do Pillow: `pip install pillow`):

    python3 tool/icon/generate_icons.py

Sobrescreve web/favicon.png, web/icons/*.png e os PNGs do
ios/Runner/Assets.xcassets/AppIcon.appiconset (tamanhos lidos do
Contents.json). O desenho é feito em 4096 px
e reduzido (supersampling = bordas suaves). Adaptado do iShinyDex.
"""

import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
S = 4096
INK = (59, 39, 27)  # #3B271B, a tinta da paleta
CREAM = (246, 236, 221)  # #F6ECDD
CREMA = (192, 128, 67)  # #C08043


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


def stroke(layer, points, width):
    """Traço com pontas e juntas redondas: um disco a cada ponto da curva
    (o `line` do Pillow deixa falhas nas juntas de uma curva grossa)."""
    canvas = ImageDraw.Draw(layer)
    r = width / 2
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        for i in range(8):
            t = i / 8
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            canvas.ellipse([x - r, y - r, x + r, y + r], fill=255)
    x, y = points[-1]
    canvas.ellipse([x - r, y - r, x + r, y + r], fill=255)


def draw(scale=1.0, light=False):
    """Desenha o ícone em S×S.

    scale < 1 encolhe o desenho (zona segura do ícone maskable); light troca
    a tinta e o creme (o ícone do app do iPhone, #192).
    """
    c = S / 2
    ground, line = (CREAM, INK) if light else (INK, CREAM)
    image = Image.new("RGB", (S, S), ground)
    canvas = ImageDraw.Draw(image)
    for radius, width in ((0.38, 0.024), (0.345, 0.010)):
        r = S * radius * scale
        canvas.ellipse([c - r, c - r, c + r, c + r], outline=line,
                       width=round(S * width * scale))
    # O grão: viewBox 48×48 em metade do ícone (o mock: 48 em 100).
    unit = S * 0.48 * scale / 48

    def at(x, y):
        return (c + (x - 24) * unit, c + (y - 24) * unit)

    # A elipse (rx 12, ry 17) em pé numa camada própria, girada 32°, como o
    # `rotate(32 24 24)` do SVG.
    body = Image.new("L", (S, S), 0)
    rx, ry = 12 * unit, 17 * unit
    ImageDraw.Draw(body).ellipse([c - rx, c - ry, c + rx, c + ry], fill=255)
    body = body.rotate(-32, resample=Image.BICUBIC, center=(c, c))
    image.paste(Image.new("RGB", (S, S), CREMA), mask=body)

    # O sulco (M17 11 c6 5 2 13 7 17 s4 7 6 10), recortado dentro do grão.
    groove = cubic(at(17, 11), at(23, 16), at(19, 24), at(24, 28))
    groove += cubic(at(24, 28), at(29, 32), at(28, 35), at(30, 38))[1:]
    cut = Image.new("L", (S, S), 0)
    stroke(cut, groove, 3.2 * unit)
    image.paste(Image.new("RGB", (S, S), ground),
                mask=ImageChops.multiply(cut, body))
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
    # Favicon: o mesmo ícone, como na prancha aprovada (16 e 48 px).
    save(full, 32, "web/favicon.png")
    # O app do iPhone: o ícone claro, sem canal alfa (a Apple recusa ícone
    # com transparência), nos tamanhos que o Contents.json pede.
    light = draw(light=True)
    icons = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
    contents = json.loads((ROOT / icons / "Contents.json").read_text())
    for entry in contents["images"]:
        side = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        save(light, round(side * scale), icons / entry["filename"])


if __name__ == "__main__":
    main()
