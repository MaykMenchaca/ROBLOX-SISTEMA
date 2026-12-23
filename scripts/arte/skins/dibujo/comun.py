"""Lo que comparten los pasos: leer las medidas, el dibujo y separar el fondo.

Medidas en studs. X: derecha de la vista de frente. Y: negativo = frente. Z: altura (piso = 0).
Vistas: F frente, B espalda, R lado derecho del personaje (mira a la derecha de la imagen), L lado izquierdo.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw

# Alturas donde dobla el cuerpo clásico de bloques en Roblox. NO se cambian: el juego gira ahí.
CADERA, RODILLA, HOMBRO, CODO = 2.0, 1.178, 3.763, 3.035
MAGENTA = (255, 0, 255)


def separar_fondo(img, tolerancia):
    """Máscara del fondo: lo que se alcanza desde las orillas con un color parecido."""
    im = img.copy()
    W, H = im.size
    orilla = [(x, y) for x in range(0, W, 16) for y in (0, H - 1)] + [(x, y) for y in range(0, H, 16) for x in (0, W - 1)]
    for p in orilla:
        if im.getpixel(p) != MAGENTA:
            ImageDraw.floodfill(im, p, MAGENTA, thresh=tolerancia)
    return (np.asarray(im) == MAGENTA).all(2)


class Dibujo:
    def __init__(self, ruta_json):
        self.c = json.load(open(ruta_json, encoding="utf-8"))
        self.carpeta = os.path.dirname(os.path.abspath(ruta_json))
        self.img = Image.open(os.path.join(self.carpeta, self.c["dibujo"])).convert("RGB")
        self.a = np.asarray(self.img).astype(float)
        self.fondo = separar_fondo(self.img, self.c.get("tolerancia_fondo", 30))
        self.S, self.piso, self.centro = self.c["px_por_stud"], self.c["piso"], self.c["vistas"]

        # Columnas que ocupa cada vista: desde su centro hasta la primera columna vacía.
        vacias = np.flatnonzero((~self.fondo).sum(0) <= 2)
        self.columnas = {}
        for v, c in self.centro.items():
            antes, luego = vacias[vacias < c], vacias[vacias > c]
            self.columnas[v] = (int(antes[-1]) + 1 if len(antes) else 0, int(luego[0]) if len(luego) else self.a.shape[1])

    def px(self, v, h, z):
        """De studs a píxeles. h es X en F y B, y es Y en R y L."""
        signo = 1 if v in "FL" else -1
        return self.centro[v] + signo * np.asarray(h) * self.S, self.piso - np.asarray(z) * self.S

    def zona(self, v, h0, h1, z0, z1):
        """Recorte en píxeles (x0, x1, y0, y1) de un rectángulo en studs."""
        xs = sorted(float(self.px(v, h, 0)[0]) for h in (h0, h1))
        return round(xs[0]), round(xs[1]), round(self.piso - z1 * self.S), round(self.piso - z0 * self.S)
