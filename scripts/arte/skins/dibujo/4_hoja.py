"""Paso 4: junta las fotos en hoja.png y mide cuánto coincide la silueta con el dibujo.

Uso: python 4_hoja.py carpeta
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from comun import Dibujo

OUT = sys.argv[1]
D = Dibujo(os.path.join(OUT, "personaje.json"))
foto = lambda n: Image.open(os.path.join(OUT, "fotos", n + ".png")).convert("RGB")
L, letra = 620, ImageFont.load_default(size=26)
filas = [[], []]
for v in "FRBL":
    # El mismo pedazo del dibujo que ve la cámara: 7 x 7 studs, a 100 píxeles por stud.
    m = 3.5 * D.S
    caja = [round(q) for q in (D.centro[v] - m, D.piso - 7 * D.S, D.centro[v] + m, D.piso)]
    lienzo = Image.new("RGB", (caja[2] - caja[0], caja[3] - caja[1]), (255, 0, 255))
    x0, x1 = D.columnas[v]
    limpio = D.a.copy()
    limpio[D.fondo] = (255, 0, 255)
    limpio[:, :x0] = limpio[:, x1:] = (255, 0, 255)
    lienzo.paste(Image.fromarray(limpio.astype("uint8")), (-caja[0], -caja[1]))
    dib, mod = lienzo.resize((700, 700), Image.NEAREST), foto(f"plano_{v}")
    rosa = lambda i: (np.abs(np.asarray(i).astype(int) - (255, 0, 255)).max(2) < 60)
    a, b = ~rosa(dib), ~rosa(mod)
    igual = (a & b).sum() / (a | b).sum()
    color = np.abs(np.asarray(dib).astype(int) - np.asarray(mod).astype(int)).mean(2)[a & b]
    print(f"PARECIDO {v}: silueta {igual:.0%}, colores casi iguales {(color < 30).mean():.0%}")
    for im, t in ((dib, f"{v} dibujo"), (mod, f"{v} modelo: silueta {igual:.0%}")):
        q = np.asarray(im).copy()
        q[rosa(im)] = 205
        im = Image.fromarray(q).resize((L, L), Image.LANCZOS)
        ImageDraw.Draw(im).text((8, 6), t, fill=(170, 0, 0), font=letra)
        filas[0 if v in "FR" else 1].append(im)
filas.append([foto(f"cerca{i}") for i in range(4)])
poses = [foto(f"pose_{p}_{l}") for p in ("quieto", "corre", "agarra") for l in ("frente", "atras")]
filas += [poses[2:], poses[:2]]
if os.path.exists(os.path.join(OUT, "fotos", "otro_cerca0.png")):
    filas.insert(2, [foto(f"otro_cerca{i}") for i in range(4)])
hoja = Image.new("RGB", (L * 4, L * len(filas)), (205, 205, 205))
for j, fila in enumerate(filas):
    for i, im in enumerate(fila):
        hoja.paste(im.resize((L, L)), (i * L, j * L))
hoja.save(os.path.join(OUT, "hoja.png"))
print("Mira", os.path.join(OUT, "hoja.png"))
