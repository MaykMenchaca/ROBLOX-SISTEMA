"""Pinta el cielo del mapa Dentro del arcade: atardecer retro con sol a rayas, montañas de neón,
ciudad y estrellas.

Uso: python scripts/arte/cielos/arcade.py <carpeta de salida>
Todo sale de este código: no usa imágenes de nadie.
"""
import sys
from pathlib import Path

import numpy as np

from caras import guardar

W, H = 8192, 4096
rng = np.random.default_rng(11)
STOPS = [
    (-90, (20, 8, 44)), (-6, (44, 14, 84)), (0, (255, 118, 150)), (5, (236, 62, 170)),
    (14, (150, 36, 176)), (30, (74, 26, 140)), (55, (32, 18, 92)), (90, (16, 12, 58)),
]
elev = 90 - (np.arange(H) + 0.5) / H * 180
lon = (np.arange(W) + 0.5) / W * 360
pano = np.zeros((H, W, 3), np.float32)
for c in range(3):
    pano[:, :, c] = np.interp(elev, [s[0] for s in STOPS], [s[1][c] for s in STOPS])[:, None]


def mix(mask, color):
    a = np.clip(mask, 0, 1)[..., None]
    pano[:] = pano * (1 - a) + np.asarray(color, np.float32) * a


def offsets(az, el):
    dx = ((lon - az + 180) % 360 - 180)[None, :] * np.cos(np.radians(elev))[:, None]
    return dx, (elev - el)[:, None]


# Estrellas
for _ in range(900):
    x, e = rng.integers(0, W), rng.uniform(14, 85)
    y, r = int((90 - e) / 180 * H), rng.integers(1, 4)
    half = int(r / max(np.cos(np.radians(e)), 0.2))
    pano[y : y + r, max(x - half, 0) : x + half + 1] = rng.choice([(255, 255, 255), (150, 230, 255), (255, 170, 240)])

# Sol a rayas, al este (zona naranja)
dx, dy = offsets(90, 13)
d = np.sqrt(dx**2 + dy**2)
mix(np.exp(-np.maximum(d - 15, 0) / 7) * 0.6, (255, 90, 170))
k = np.clip((dy + 15) / 30, 0, 1)[..., None] * np.ones((1, W, 1))
sun = np.array((255, 60, 150)) * (1 - k) + np.array((255, 226, 92)) * k
bands = np.ones(H)
for i in range(7):  # rayas cada vez más gruesas hacia abajo
    bands[np.abs(elev - (14 - i * 2.9)) < 0.18 + i * 0.13] = 0
a = (np.clip((15 - d) / 0.08, 0, 1) * bands[:, None])[..., None]
pano[:] = pano * (1 - a) + sun * a

# Planeta con anillo, al oeste (zona azul)
dx, dy = offsets(270, 24)
d = np.sqrt(dx**2 + dy**2)
mix(np.exp(-np.maximum(d - 11, 0) / 5) * 0.4, (70, 190, 255))
u, v = dx * 0.94 + dy * 0.34, -dx * 0.34 + dy * 0.94
ring = np.sqrt((u / 21) ** 2 + (v / 4.6) ** 2)
band = (np.clip((1 - ring) * 60, 0, 1) * np.clip((ring - 0.74) * 60, 0, 1))
mix(band, (255, 130, 220))
shade = np.clip(0.62 + (dy - dx * 0.5) / 26 + 0.07 * np.sign(np.sin(v * 1.7)), 0, 1)[..., None]
planet = np.array((40, 60, 170)) * (1 - shade) + np.array((110, 235, 255)) * shade
a = np.clip((11 - d) / 0.08, 0, 1)[..., None]
pano[:] = pano * (1 - a) + planet * a
mix(band * (v < 0), (255, 130, 220))

# Nubes de pixeles
for i in range(16):
    az, el = i * 22.5 + rng.uniform(-6, 6), rng.uniform(17, 34)
    if min(abs((az - s + 180) % 360 - 180) for s in (90, 270)) < 26:
        continue
    cell, width = 0.9, int(rng.integers(9, 17))
    for row in range(4):
        left = int(rng.integers(0, 3)) + row * int(rng.integers(1, 3))
        right = width - int(rng.integers(0, 3)) - row * int(rng.integers(1, 3))
        if right > left:
            cols = np.arange(int((az + left * cell) / 360 * W), int((az + right * cell) / 360 * W)) % W
            rows = (elev > el + row * cell) & (elev <= el + (row + 1) * cell)
            tint = np.array((255, 150, 220)) if row else np.array((190, 70, 200))
            pano[np.ix_(rows, cols)] = pano[np.ix_(rows, cols)] * 0.45 + tint * 0.55

# Ciudad detrás de la zona azul
x = 225.0
while x < 315:
    w, h = rng.uniform(1.4, 3.4), rng.uniform(2.5, 9.5)
    cols = np.where((lon >= x) & (lon < x + w))[0]
    rows = np.where((elev < h) & (elev > -3))[0]
    pano[np.ix_(rows, cols)] = (30, 14, 70)
    pano[np.ix_(rows[:4], cols)] = (90, 220, 255)
    for wy in np.arange(0.8, h - 0.6, 0.7):
        for wx in np.arange(x + 0.25, x + w - 0.35, 0.5):
            if rng.random() < 0.45:
                r2 = np.where((elev > wy) & (elev < wy + 0.3))[0]
                c2 = np.where((lon > wx) & (lon < wx + 0.24))[0]
                pano[np.ix_(r2, c2)] = [(255, 214, 110), (110, 230, 255), (255, 120, 210)][rng.integers(3)]
    x += w

# Montañas de alambre
for low, high, body, line, start in (
    (3, 11, (54, 18, 104), (190, 70, 230), 0), (1, 6.5, (26, 10, 62), (70, 220, 255), 1),
):
    xs = np.arange(0, 360, 5.0)
    hs = rng.uniform(low, high, len(xs)) * np.where(np.arange(len(xs)) % 2, 1, 0.5)
    near = np.minimum(np.abs((xs - 90 + 180) % 360 - 180), np.abs((xs - 270 + 180) % 360 - 180))
    hs *= np.clip((near - 8) / 24, 0.12, 1)
    ridge = np.interp(lon, np.append(xs, 360), np.append(hs, hs[0]))
    e = elev[:, None]
    mix((e < ridge) & (e > -8), body)
    fan = np.zeros((H, W))
    for t in (0.35, 0.68):  # líneas que bajan desde cada pico
        fan = np.maximum(fan, np.clip(1 - np.abs(e - ridge * t) / 0.05, 0, 1) * 0.5)
    cell = (lon / 5.0) % 1
    edge = np.minimum(cell, 1 - cell) * 5.0
    fan = np.maximum(fan, np.clip(1 - edge[None, :] / 0.07, 0, 1) * 0.6 * ((e < ridge) & (e > -8)))
    mix(fan, line)
    mix(np.clip(1.4 - np.abs(e - ridge) / 0.09, 0, 1), line)

guardar(pano, Path(sys.argv[1]))
