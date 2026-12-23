"""Paso 1: encuentra las 4 vistas del dibujo y pone una cuadrícula en studs para leer las medidas.

Uso: python 1_medir.py dibujo.png carpeta [--orden F,R,B,L] [--hombro Y] [--tolerancia 30]
Crea personaje.json (si no existe), medidas_cuerpo.png y medidas_cabeza.png.
"""
import argparse
import json
import os
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from comun import separar_fondo

p = argparse.ArgumentParser()
p.add_argument("dibujo")
p.add_argument("carpeta")
p.add_argument("--orden", default="F,R,B,L", help="vistas de izquierda a derecha en la imagen")
p.add_argument("--hombro", type=int, help="fila en píxeles de lo alto del hombro, si no lo encuentra bien")
p.add_argument("--tolerancia", type=int, default=30, help="cuánto puede variar el color del fondo")
o = p.parse_args()

img = Image.open(o.dibujo).convert("RGB")
figura = ~separar_fondo(img, o.tolerancia)
W, H = img.size

# Cada vista es un grupo de columnas con dibujo, separado de los demás por columnas vacías.
llenas = figura.sum(0) > 2
grupos, ini = [], None
for x in range(W + 1):
    if x < W and llenas[x]:
        ini = x if ini is None else ini
    elif ini is not None:
        if x - ini > W * 0.03:
            grupos.append((ini, x))
        ini = None
orden = o.orden.split(",")
assert len(grupos) == len(orden) == 4, f"encontré {len(grupos)} vistas {grupos}: sepáralas bien o cambia --tolerancia"
G = dict(zip(orden, grupos))


def ancho(v, y):
    x0, x1 = G[v]
    c = np.flatnonzero(figura[y, x0:x1])
    return (x0 + c[0], x0 + c[-1] + 1) if len(c) else (0, 0)


filas = np.flatnonzero(figura[:, slice(*G["F"])].any(1))
piso, techo = int(filas[-1]) + 1, int(filas[0])
anchos = np.array([np.subtract(*ancho("F", y)[::-1]) for y in range(techo, piso)])
hombro = o.hombro or techo + int(np.flatnonzero(anchos > anchos[len(anchos) // 3 :].max() * 0.85)[0])
S = (piso - hombro) / 4  # del piso al hombro siempre hay 4 studs
en = lambda z0, z1: range(round(piso - z1 * S), round(piso - z0 * S))
centro = {v: float(np.median([sum(ancho(v, y)) / 2 for y in en(0.7, 1.7)])) for v in G}
medio = lambda v, z0, z1: round(float(np.median([np.subtract(*ancho(v, y)[::-1]) for y in en(z0, z1)])) / 2 / S, 2)
pierna, brazo, fondo = medio("F", 0.7, 1.7), medio("F", 3.1, 3.5), medio("R", 0.7, 1.7)

os.makedirs(o.carpeta, exist_ok=True)
destino = os.path.join(o.carpeta, "dibujo.png")
if os.path.abspath(o.dibujo) != os.path.abspath(destino):
    shutil.copyfile(o.dibujo, destino) if o.dibujo.lower().endswith(".png") else img.save(destino)
ruta = os.path.join(o.carpeta, "personaje.json")
if os.path.exists(ruta):
    print("personaje.json ya existe: no lo toco")
else:
    datos = {
        "nombre": "Personaje",
        "dibujo": "dibujo.png",
        "tolerancia_fondo": o.tolerancia,
        "vistas": {v: round(c, 1) for v, c in centro.items()},
        "piso": piso,
        "px_por_stud": round(S, 2),
        "cuerpo": {
            "torso": {"ancho": pierna, "fondo": fondo, "cintura": 2.3},
            "brazo": {"x": [round(pierna + 0.02, 2), brazo], "fondo": fondo, "muneca": 2.3},
            "pierna": {"x": [0, pierna], "fondo": fondo, "tobillo": 0.3, "punta": round(fondo + 0.15, 2)},
        },
        "cabeza": {"menton": 4.0, "alto": 5.2, "ancho": 0.55, "frente": 0.6, "atras": 0.5, "lados": "lisos"},
    }
    json.dump(datos, open(ruta, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(f"px_por_stud {S:.1f}  piso {piso}  hombro {hombro}  centros {centro}")
if S < 90:
    print("AVISO: dibujo chico; con menos de 90 px por stud la cara sale borrosa")


def cuadricula(nombre, z0, z1, paso, fuerte, escala):
    letra, partes = ImageFont.load_default(size=15), []
    for v in "FRBL":
        x0, x1 = G[v]
        y0, y1 = max(0, round(piso - z1 * S)), min(H, round(piso - z0 * S))
        im = img.crop((x0 - 30, y0, x1 + 30, y1)).resize((round((x1 - x0 + 60) * escala), round((y1 - y0) * escala)), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        sg = 1 if v in "FL" else -1
        for i in range(-60, 61):
            h = i * paso
            x = (centro[v] + sg * h * S - x0 + 30) * escala
            mayor = abs(h / fuerte - round(h / fuerte)) < 1e-6
            if 0 <= x < im.size[0]:
                d.line((x, 0, x, im.size[1]), fill=(255, 0, 0) if mayor else (255, 170, 170), width=1)
                if mayor:
                    d.text((x + 2, 2), f"{h:g}", fill=(200, 0, 0), font=letra)
        for i in range(0, 200):
            z = i * paso
            y = (piso - z * S - y0) * escala
            mayor = abs(z / fuerte - round(z / fuerte)) < 1e-6
            if 0 <= y < im.size[1]:
                d.line((0, y, im.size[0], y), fill=(0, 0, 255) if mayor else (170, 170, 255), width=1)
                if mayor:
                    d.text((2, y - 17), f"{z:g}", fill=(0, 0, 200), font=letra)
        d.text((im.size[0] // 2, 20), v, fill=(0, 130, 0), font=ImageFont.load_default(size=30))
        partes.append(im)
    hoja = Image.new("RGB", (sum(i.size[0] for i in partes) + 30, partes[0].size[1]), "white")
    x = 0
    for im in partes:
        hoja.paste(im, (x, 0))
        x += im.size[0] + 10
    hoja.save(os.path.join(o.carpeta, nombre))


alto = (piso - techo) / S
cuadricula("medidas_cuerpo.png", 0, 4.2, 0.1, 0.5, 170 / S)
cuadricula("medidas_cabeza.png", 3.8, alto + 0.1, 0.05, 0.25, 330 / S)
print("Mira medidas_cuerpo.png y medidas_cabeza.png: rojo = a los lados, azul = altura")
