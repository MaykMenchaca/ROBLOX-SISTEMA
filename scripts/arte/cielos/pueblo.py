"""Pinta el cielo del Pueblo de la Niebla: noche azul con luna grande, estrellas, nubes y lomas.

Uso: python scripts/arte/cielos/pueblo.py <carpeta de salida>
Todo sale de este código: no usa imágenes de nadie.
"""
import sys
from pathlib import Path

import numpy as np

from caras import guardar

W, H = 4096, 2048
rng = np.random.default_rng(7)
STOPS = [(-90, (30, 38, 62)), (-4, (84, 100, 142)), (4, (96, 114, 158)), (14, (66, 84, 134)),
         (32, (34, 46, 92)), (60, (20, 28, 64)), (90, (14, 20, 50))]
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


for _ in range(700):  # estrellas
    x, e = rng.integers(0, W), rng.uniform(20, 86)
    y, r = int((90 - e) / 180 * H), int(rng.integers(1, 3))
    half = int(r / max(np.cos(np.radians(e)), 0.2) / 2)
    pano[y : y + r, max(x - half, 0) : x + half + 1] = np.array((205, 220, 255)) * rng.uniform(0.55, 1)

# Luna: al norte, detrás de la iglesia vista desde la calle principal.
dx, dy = offsets(24, 33)
d = np.sqrt(dx**2 + dy**2)
mix(np.exp(-np.maximum(d - 8, 0) / 9) * 0.5, (150, 178, 235))
moon = np.clip((8 - d) / 0.12, 0, 1)
mix(moon, (234, 240, 255))
for cx, cy, cr in ((-2.6, 2.4, 1.7), (2.4, -1.2, 1.3), (-0.6, -3.6, 1.0), (3.4, 3.2, 0.8), (-4.6, -1.6, 0.9)):
    mix(np.clip((cr - np.sqrt((dx - cx) ** 2 + (dy - cy) ** 2)) / 0.12, 0, 1) * moon, (200, 211, 240))

for i in range(26):  # nubes alargadas
    az, el, size = i * 13.8 + rng.uniform(-6, 6), rng.uniform(8, 30), rng.uniform(5, 11)
    dx, dy = offsets(az, el)
    for _ in range(5):
        ox, oy, k = rng.uniform(-size, size), rng.uniform(-0.8, 0.8), rng.uniform(0.35, 0.8)
        mix((1 - ((dx - ox) / (size * k)) ** 2 - ((dy - oy) / (size * k * 0.22)) ** 2) * 0.5, (104, 124, 172))

for low, high, color in ((2.5, 7, (74, 90, 134)), (0.5, 4, (60, 74, 114))):  # lomas
    xs = np.arange(0, 360, 12.0)
    hs = rng.uniform(low, high, len(xs))
    ridge = np.interp(lon, np.append(xs, 360), np.append(hs, hs[0]))
    ridge = np.convolve(np.tile(ridge, 3), np.hanning(120) / np.hanning(120).sum(), "same")[W : 2 * W]
    mix((ridge[None, :] - elev[:, None]) / 0.08, color)

guardar(pano, Path(sys.argv[1]))
