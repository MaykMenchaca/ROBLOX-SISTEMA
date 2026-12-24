"""Pinta el cielo del mapa Planeta Esmeralda: verde lima, horizonte amarillo, nubes crema y soles.

Uso: python scripts/arte/cielos/esmeralda.py <carpeta de salida>
Escribe las 6 caras (Ft, Bk, Lf, Rt, Up, Dn). Todo sale de este código: no usa imágenes de nadie.
"""
import sys
from pathlib import Path

import numpy as np

from caras import guardar

W, H = 8192, 4096  # panorama; luego se recorta en 6 caras
rng = np.random.default_rng(7)

# Color según la altura sobre el horizonte (grados)
STOPS = [
    (-90, (54, 150, 96)), (-8, (96, 178, 96)), (0, (246, 244, 176)), (7, (226, 236, 128)),
    (18, (160, 212, 82)), (38, (92, 178, 58)), (90, (44, 132, 50)),
]
elev = 90 - (np.arange(H) + 0.5) / H * 180
pano = np.zeros((H, W, 3), np.float32)
for c in range(3):
    pano[:, :, c] = np.interp(elev, [s[0] for s in STOPS], [s[1][c] for s in STOPS])[:, None]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def disc(az, el, radius, color, glow, shade=0.0):
    """Sol o planeta: círculo limpio (en grados), con resplandor y sombra opcional."""
    lon = (np.arange(W) + 0.5) / W * 360
    dx = ((lon - az + 180) % 360 - 180)[None, :] * np.cos(np.radians(elev))[:, None]
    dy = (elev - el)[:, None]
    d = np.sqrt(dx * dx + dy * dy)
    if glow:
        g = np.exp(-np.maximum(d - radius, 0) / (radius * 0.9))[:, :, None] * glow
        pano[:] = pano * (1 - g) + np.array((255, 252, 206)) * g
    k = 1 - shade * smooth(-radius, radius, dx * 0.7 - dy * 0.7)
    a = (1 - smooth(radius - 0.06, radius + 0.06, d))[:, :, None]
    pano[:] = pano * (1 - a) + np.array(color)[None, None, :] * k[:, :, None] * a


def cloud(az, el, width):
    """Nube de caricatura: bolas sobre una base plana, clara arriba y verdosa abajo."""
    tall = width * 0.34
    x0, x1 = az - width * 0.75, az + width * 0.75
    ix = np.arange(int(x0 / 360 * W), int(x1 / 360 * W))
    iy = np.where((elev > el - tall * 0.4) & (elev < el + tall * 1.8))[0]
    lon = (ix + 0.5) / W * 360 - az
    lat = elev[iy] - el
    X, Y = np.meshgrid(lon, lat)
    body = np.full(X.shape, -9.0)
    light = np.full(X.shape, -9.0)
    for _ in range(17):
        px = np.clip(rng.normal(0, 0.23), -0.5, 0.5) * width
        r = tall * (0.62 * (1 - abs(px) / width * 1.5) + 0.12) * rng.uniform(0.7, 1.1)
        py = r * rng.uniform(0.15, 0.75)
        body = np.maximum(body, r - np.hypot(X - px, (Y - py) * 1.15))
        light = np.maximum(light, r * 0.86 - np.hypot(X - px + r * 0.16, (Y - py - r * 0.24) * 1.15))
    for _ in range(4):  # flecos largos de la base
        px, half = rng.uniform(-0.3, 0.3) * width, rng.uniform(0.2, 0.36) * width
        r = tall * 0.13
        body = np.maximum(body, r - np.hypot(np.maximum(np.abs(X - px) - half, 0) * 0.35, (Y - r * 0.4) * 1.3))
    edge = 0.05
    a = (smooth(-edge, edge, body) * smooth(-tall * 0.14, tall * 0.02, Y))[:, :, None]
    lit = smooth(-edge * 2, edge * 4, light)[:, :, None]
    color = np.array((214, 222, 140)) * (1 - lit) + np.array((255, 250, 214)) * lit
    cols = ix % W
    block = pano[np.ix_(iy, cols)]
    pano[np.ix_(iy, cols)] = block * (1 - a) + color * a


disc(118, 33, 13, (206, 226, 150), 0, 0.3)   # planeta pálido, muy grande
disc(205, 24, 4.6, (255, 253, 224), 0.6)     # sol principal
disc(228, 38, 2.2, (255, 244, 190), 0.35)    # segundo sol
disc(290, 27, 6.5, (246, 162, 84), 0.12, 0.3)  # planeta naranja
SOLES = (118, 205, 228, 290)
for i in range(15):
    cloud(i * 24 + rng.uniform(-7, 7), rng.uniform(1.5, 6), rng.uniform(10, 22))
for i in range(11):
    az = i * 32.7 + rng.uniform(-9, 9)
    if min(abs((az - sol + 180) % 360 - 180) for sol in SOLES) > 17:  # no tapa los soles
        cloud(az, rng.uniform(12, 24), rng.uniform(16, 30))
for i in range(5):
    cloud(i * 72 + 20 + rng.uniform(-12, 12), rng.uniform(44, 54), rng.uniform(22, 34))

guardar(pano, Path(sys.argv[1]))
