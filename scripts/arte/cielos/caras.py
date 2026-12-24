"""Corta un cielo panorámico en las 6 caras que pide Roblox (Ft, Bk, Lf, Rt, Up, Dn)."""
from pathlib import Path

import numpy as np
from PIL import Image

FACE = 1024
# Hacia dónde mira cada cara, su derecha y su arriba (comprobado en Studio).
# En el panorama, 0° es -Z, 90° es +X, 180° es +Z y 270° es -X.
FACES = {
    "Ft": ((0, 0, -1), (1, 0, 0), (0, 1, 0)),
    "Bk": ((0, 0, 1), (-1, 0, 0), (0, 1, 0)),
    "Lf": ((1, 0, 0), (0, 0, 1), (0, 1, 0)),
    "Rt": ((-1, 0, 0), (0, 0, -1), (0, 1, 0)),
    "Up": ((0, 1, 0), (0, 0, 1), (-1, 0, 0)),
    "Dn": ((0, -1, 0), (0, 0, 1), (1, 0, 0)),
}


def guardar(pano: np.ndarray, out: Path) -> None:
    height, width = pano.shape[:2]
    out.mkdir(parents=True, exist_ok=True)
    t = (np.arange(FACE) + 0.5) / FACE * 2 - 1
    U, V = np.meshgrid(t, -t)
    for name, (f, r, u) in FACES.items():
        d = np.array(f)[None, None] + U[..., None] * np.array(r) + V[..., None] * np.array(u)
        d = d / np.linalg.norm(d, axis=2, keepdims=True)
        lon = np.degrees(np.arctan2(d[..., 0], -d[..., 2])) % 360
        lat = np.degrees(np.arcsin(d[..., 1]))
        fx, fy = lon / 360 * width - 0.5, (90 - lat) / 180 * height - 0.5
        x0, y0 = np.floor(fx).astype(int), np.clip(np.floor(fy).astype(int), 0, height - 2)
        ax, ay = (fx - x0)[..., None], np.clip(fy - y0, 0, 1)[..., None]
        x1 = (x0 + 1) % width
        x0 = x0 % width
        face = (pano[y0, x0] * (1 - ax) + pano[y0, x1] * ax) * (1 - ay)
        face += (pano[y0 + 1, x0] * (1 - ax) + pano[y0 + 1, x1] * ax) * ay
        Image.fromarray(np.clip(face, 0, 255).astype(np.uint8)).save(out / f"cielo_{name}.png")
    small = Image.fromarray(np.clip(pano, 0, 255).astype(np.uint8)).resize((1600, 800))
    small.save(out / "panorama.png")
