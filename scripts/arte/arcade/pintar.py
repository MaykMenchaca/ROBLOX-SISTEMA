"""Pinta las imágenes del mapa Dentro del arcade: pantallas y letreros de 8 juegos inventados,
la alfombra de neón y la cuadrícula.

Uso: python scripts/arte/arcade/pintar.py <carpeta de salida>
Todo sale de este código: los juegos, sus nombres y sus dibujos son nuestros.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
random.seed(5)
SW, SH = 128, 112  # pixeles de cada pantalla
FONT = "C:/Windows/Fonts/ariblk.ttf"

NEGRO, BLANCO = (14, 10, 30), (255, 255, 255)
ROSA, CIAN, AMAR = (255, 70, 180), (60, 225, 255), (255, 214, 70)
VERDE, MORA, ROJO, NARA = (100, 235, 110), (150, 90, 255), (255, 70, 90), (255, 150, 50)


def text(d, xy, value, size, color, anchor="mm"):
    d.fontmode = "1"
    d.text(xy, value, font=ImageFont.truetype(FONT, size), fill=color, anchor=anchor)


def sprite(d, x, y, rows, colors, k=1):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in colors:
                d.rectangle((x + i * k, y + j * k, x + i * k + k - 1, y + j * k + k - 1), colors[ch])


def screen(bg):
    im = Image.new("RGB", (SW, SH), bg)
    return im, ImageDraw.Draw(im)


def coin(d, x, y, r=4):
    d.ellipse((x - r, y - r, x + r, y + r), AMAR, NARA)
    d.line((x, y - r + 2, x, y + r - 2), NARA)


def salta():
    im, d = screen((70, 120, 255))
    for x, y in ((12, 22), (74, 14), (104, 32)):
        d.rectangle((x, y, x + 18, y + 4), BLANCO)
        d.rectangle((x + 4, y - 4, x + 13, y), BLANCO)
    d.polygon([(0, 96), (24, 60), (52, 96)], (60, 180, 120))
    d.polygon([(70, 96), (100, 52), (130, 96)], (60, 180, 120))
    d.rectangle((0, 96, SW, SH), (150, 84, 60))
    d.rectangle((0, 94, SW, 99), VERDE)
    for x, y in ((30, 70), (54, 54), (80, 40)):
        d.rectangle((x, y, x + 19, y + 6), NARA, (170, 80, 30))
        coin(d, x + 10, y - 8)
    d.rectangle((34, 48, 46, 60), ROSA, NEGRO)  # el cubo saltarín
    d.rectangle((37, 51, 38, 54), NEGRO)
    d.rectangle((42, 51, 43, 54), NEGRO)
    text(d, (4, 7), "1200", 9, BLANCO, "lm")
    return im


def turbo():
    im, d = screen((46, 14, 90))
    for i in range(52):
        d.line((0, i, SW, i), (60 + i * 3, 16 + i, 100 + i))
    for y in range(18, 53):
        half = math.sqrt(max(0, 24**2 - (y - 42) ** 2))
        if y < 34 or y % 4:
            d.line((64 - half, y, 64 + half, y), (255, 220 - (y - 18) * 4, 80 + y))
    d.rectangle((0, 52, SW, SH), (34, 12, 66))
    d.polygon([(58, 52), (70, 52), (134, SH), (-6, SH)], (50, 48, 70))
    for a in (-6, 134):
        d.line((58 if a < 0 else 70, 52, a, SH), CIAN, 2)
    for t0, t1 in ((0.1, 0.2), (0.32, 0.5), (0.7, 1)):
        d.polygon([(64 - t0 * 3, 52 + t0 * 60), (64 + t0 * 3, 52 + t0 * 60),
                   (64 + t1 * 3, 52 + t1 * 60), (64 - t1 * 3, 52 + t1 * 60)], AMAR)
    d.rectangle((48, 88, 80, 100), ROSA)
    d.polygon([(52, 88), (56, 79), (72, 79), (76, 88)], (120, 230, 255))
    d.rectangle((50, 91, 56, 94), ROJO)
    d.rectangle((72, 91, 78, 94), ROJO)
    d.rectangle((49, 100, 55, 104), NEGRO)
    d.rectangle((73, 100, 79, 104), NEGRO)
    text(d, (124, 7), "240 KM", 9, AMAR, "rm")
    return im


def gemas():
    im, d = screen((30, 16, 70))
    d.rectangle((17, 13, 110, 106), (18, 10, 44), CIAN)
    kinds = [ROSA, CIAN, AMAR, VERDE, NARA]
    for r in range(6):
        for c in range(6):
            x, y = 26 + c * 15, 22 + r * 15
            col = kinds[(c * 2 + r * 3 + (c * r) % 3) % 5]
            dark = tuple(int(v * 0.6) for v in col)
            d.polygon([(x, y - 6), (x + 6, y), (x, y + 6), (x - 6, y)], col, dark)
            d.polygon([(x - 2, y - 2), (x, y - 4), (x + 1, y - 2)], BLANCO)
    d.rectangle((48, 44, 63, 59), None, BLANCO)
    text(d, (64, 7), "COMBO X5", 9, AMAR)
    return im


def moneda():
    im, d = screen(NEGRO)
    for i in range(24):
        a = i / 24 * 2 * math.pi
        d.polygon([(64, 46), (64 + 130 * math.cos(a), 46 + 130 * math.sin(a)),
                   (64 + 130 * math.cos(a + 0.13), 46 + 130 * math.sin(a + 0.13))], (62, 24, 110))
    d.ellipse((40, 22, 88, 70), NARA)
    d.ellipse((43, 24, 85, 66), AMAR)
    d.ellipse((49, 30, 79, 60), None, NARA, 2)
    d.polygon([(64 + (12 if i % 2 == 0 else 5) * math.sin(i * math.pi / 5),
                45 - (12 if i % 2 == 0 else 5) * math.cos(i * math.pi / 5)) for i in range(10)], NARA)
    text(d, (64, 84), "INSERTA", 14, CIAN)
    text(d, (64, 100), "MONEDA", 14, ROSA)
    return im


def burbujas():
    im, d = screen((16, 60, 140))
    for i in range(SH):
        d.line((0, i, SW, i), (14, 120 - i * 2 // 3, 200 - i // 2))
    d.rectangle((0, 100, SW, SH), (230, 200, 120))
    for x, h, col in ((12, 30, ROSA), (20, 20, NARA), (104, 34, VERDE), (114, 22, VERDE), (96, 16, ROSA)):
        d.line([(x + (2 if j % 8 < 4 else -2), 100 - j) for j in range(0, h, 2)], col, 4)
    for x, y, col, s in ((70, 30, NARA, 1), (28, 48, AMAR, 1), (84, 72, ROSA, -1)):
        d.ellipse((x - 9, y - 6, x + 9, y + 6), col)
        d.polygon([(x - s * 8, y), (x - s * 16, y - 6), (x - s * 16, y + 6)], col)
        d.ellipse((x + s * 4 - 2, y - 3, x + s * 4 + 2, y + 1), BLANCO)
        d.point((x + s * 5, y - 1), NEGRO)
    for _ in range(16):
        x, y, r = random.randint(8, 120), random.randint(12, 92), random.randint(1, 4)
        d.ellipse((x - r, y - r, x + r, y + r), None, (190, 240, 255))
    text(d, (64, 7), "NIVEL 3", 9, BLANCO)
    return im


def burger():
    im, d = screen((255, 170, 90))
    for i in range(0, SW, 16):
        d.rectangle((i, 0, i + 7, SH), (255, 186, 104))
    d.rectangle((0, 98, SW, SH), (170, 60, 70))
    y = 97
    stack = [((214, 132, 60), 7), ((110, 56, 40), 6), (VERDE, 3), (AMAR, 3), ((110, 56, 40), 6),
             (ROJO, 4), (VERDE, 3), ((110, 56, 40), 6), (AMAR, 3)]
    for i, (col, h) in enumerate(stack):
        x = 64 + [0, 1, -2, 2, 0, -1, 2, -1, 1][i]
        d.rectangle((x - 26, y - h, x + 26, y), col, tuple(int(v * 0.75) for v in col))
        y -= h + 1
    d.pieslice((38, 14, 90, 50), 180, 360, (230, 150, 70), (170, 96, 40))
    for x, yy in ((52, 24), (62, 19), (72, 25), (80, 28), (58, 28)):
        d.rectangle((x, yy, x + 2, yy + 1), (255, 240, 200))
    text(d, (4, 8), "X9", 12, ROJO, "lm")
    return im


def muros():
    im, d = screen((12, 10, 36))
    for r, col in enumerate((ROJO, NARA, AMAR, VERDE, CIAN, MORA)):
        for c in range(8):
            if (r, c) in ((5, 3), (5, 4), (4, 4), (5, 5), (3, 4)):
                continue
            x, y = 1 + c * 16, 16 + r * 8
            d.rectangle((x, y, x + 13, y + 5), col)
            d.line((x, y, x + 13, y), BLANCO)
    d.rectangle((46, 100, 78, 104), CIAN)
    for i in range(5):
        k = 60 + i * 45
        d.rectangle((60 + i * 2, 88 - i * 9, 62 + i * 2, 90 - i * 9), (k, k, k))
    text(d, (124, 7), "VIDAS 3", 9, ROSA, "rm")
    return im


def zombie():
    im, d = screen((40, 22, 84))
    d.ellipse((86, 8, 112, 34), (250, 240, 190))
    for x in (6, 100):
        d.rectangle((x, 60, x + 22, 96), (26, 14, 58))
        for wy in (66, 78):
            d.rectangle((x + 4, wy, x + 8, wy + 5), AMAR)
            d.rectangle((x + 13, wy, x + 17, wy + 5), AMAR)
    d.rectangle((0, 94, SW, SH), (70, 50, 120))
    face = ["..hhhhhhhh..", ".hhhhhhhhhh.", ".hggggggggh.", "gggggggggggg", "gwwwggggwwgg", "gwkwggggwkgg",
            "gwwwggggwwgg", "gggggnnggggg", "gggggggggggg", "ggkkkkkkkkgg", "ggkwkkwkkwgg", ".gggggggggg."]
    sprite(d, 34, 26, face, {"h": (50, 40, 70), "g": (120, 214, 100), "w": BLANCO, "k": NEGRO, "n": (84, 164, 76)}, 5)
    text(d, (64, 104), "¡CORRE!", 13, ROSA)
    return im


GAMES = [
    ("SALTACUBO", salta, ((70, 90, 255), (30, 30, 130)), AMAR),
    ("TURBO NEÓN", turbo, ((255, 60, 170), (70, 20, 120)), CIAN),
    ("GEMAS", gemas, ((40, 210, 220), (30, 50, 140)), BLANCO),
    ("SUPERMONEDA", moneda, ((255, 200, 50), (230, 90, 30)), (255, 255, 255)),
    ("BURBUJAS", burbujas, ((60, 200, 255), (20, 70, 180)), BLANCO),
    ("TORRE BURGER", burger, ((255, 120, 60), (190, 30, 60)), AMAR),
    ("ROMPEMUROS", muros, ((140, 80, 255), (50, 20, 120)), VERDE),
    ("EL ZOMBIE", zombie, ((90, 220, 90), (20, 90, 70)), NEGRO),
]
for part in range(2):
    sheet = Image.new("RGB", (1024, 896))
    for i in range(4):
        big = GAMES[part * 4 + i][1]().resize((512, 448), Image.NEAREST)
        d = ImageDraw.Draw(big, "RGBA")
        for y in range(0, 448, 4):  # líneas de televisor viejo
            d.line((0, y, 512, y), (0, 0, 0, 60))
        sheet.paste(big, (i % 2 * 512, i // 2 * 448))
    sheet.save(out / f"arc_pantallas{part + 1}.png")

signs = Image.new("RGB", (1024, 640))
for i, (name, _, (top, low), color) in enumerate(GAMES):
    im = Image.new("RGB", (1024, 320))
    d = ImageDraw.Draw(im)
    for y in range(320):
        d.line((0, y, 1024, y), tuple(int(a + (b - a) * y / 320) for a, b in zip(top, low)))
    for k in range(-3, 12):
        d.polygon([(k * 110, 320), (k * 110 + 50, 320), (k * 110 + 210, 0), (k * 110 + 160, 0)],
                  tuple(min(255, int(a * 0.55 + b * 0.55)) for a, b in zip(top, low)))
    size = 200
    while ImageFont.truetype(FONT, size).getlength(name) > 900:
        size -= 4
    d.text((512, 156), name, font=ImageFont.truetype(FONT, size), fill=color, anchor="mm",
           stroke_width=14, stroke_fill=(20, 8, 40) if color != NEGRO else (190, 255, 150))
    d.rectangle((0, 0, 1023, 319), None, (255, 255, 255), 12)
    signs.paste(im.resize((512, 160), Image.LANCZOS), (i % 2 * 512, i // 2 * 160))
signs.save(out / "arc_letreros.png")

# Alfombra: confeti de neón que se repite sin costuras.
N = 1024
rug = Image.new("RGB", (N, N), (24, 16, 58))
d = ImageDraw.Draw(rug)


def wrapped(points, draw):
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            draw([(x + ox, y + oy) for x, y in points])


for _ in range(1400):
    x, y = random.randrange(N), random.randrange(N)
    d.rectangle((x, y, x + 2, y + 2), (70, 50, 130))
spots = []
while len(spots) < 40:
    x, y = random.uniform(0, N), random.uniform(0, N)
    if all(math.hypot((x - a + N / 2) % N - N / 2, (y - b + N / 2) % N - N / 2) > 118 for a, b in spots):
        spots.append((x, y))
for i, (x, y) in enumerate(spots):
    col, a = (ROSA, CIAN, AMAR, VERDE, MORA, NARA)[i % 6], random.uniform(0, 2 * math.pi)
    ca, sa = math.cos(a), math.sin(a)

    def turn(pts):
        return [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in pts]

    kind = i % 5
    if kind == 0:
        wrapped(turn([(t * 5, 20 * math.sin(t * 0.62)) for t in range(-12, 13)]), lambda p: d.line(p, col, 11, "curve"))
    elif kind == 1:
        wrapped(turn([(0, -36), (32, 22), (-32, 22), (0, -36), (32, 22)]), lambda p: d.line(p, col, 9, "curve"))
    elif kind == 2:
        wrapped([(x, y)], lambda p: d.ellipse((p[0][0] - 27, p[0][1] - 27, p[0][0] + 27, p[0][1] + 27), None, col, 10))
    elif kind == 3:
        wrapped(turn([(-54, 14), (-27, -16), (0, 14), (27, -16), (54, 14)]), lambda p: d.line(p, col, 11, "curve"))
    else:
        wrapped(turn([((34 if k % 2 == 0 else 14) * math.sin(k * math.pi / 5),
                       (34 if k % 2 == 0 else 14) * math.cos(k * math.pi / 5)) for k in range(10)]), lambda p: d.polygon(p, col))
rug.save(out / "arc_alfombra.png")

# Cuadrícula blanca con brillo y fondo transparente: el mapa le da color.
grid = Image.new("RGBA", (512, 512), (255, 255, 255, 0))
px = grid.load()
for y in range(512):
    for x in range(512):
        e = min(x, 511 - x, y, 511 - y)
        px[x, y] = (255, 255, 255, int(255 if e < 5 else 120 * math.exp(-(e - 5) / 16)))
grid.save(out / "arc_cuadricula.png")
