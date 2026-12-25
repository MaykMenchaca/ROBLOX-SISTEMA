"""Pinta las hebras sobre la hoja del cabello y saca una textura por color.

Lo llama cabello.py. Lee hoja.json y horno.npz (los hace malla.py) y deja tex_<color>.png de 1024 x 1024.
Si no hay horno.npz (vuelta rápida) pinta igual, solo que sin sombras.
La forma de pintar es la misma para todos los colores: primero claros y oscuros, y al final cada color.
"""
import json, os, sys, zlib
import numpy as np
from PIL import Image, ImageFilter

COLORES = {  # sombra, base, claro, brillo; acentos = ligas y adornos; 'puntas' aclara hacia abajo; 'mechas' pinta mechas de otro color
    "negro":   dict(pelo=["#0a0a0f", "#191920", "#2d2d38", "#77778c"], acentos=["#b9a3f5", "#ff8f8a"], puntas=0.02),
    "castano": dict(pelo=["#2b1610", "#5a3421", "#8f6040", "#d6a678"], acentos=["#f2c9b8", "#ffd27a"], puntas=0.10),
    "rubio":   dict(pelo=["#94602f", "#d3a263", "#f2d294", "#fff4d2"], acentos=["#7fd1bd", "#ff8f8a"], puntas=0.06),
    "rosa":    dict(pelo=["#9b4a62", "#d98799", "#f5b7c2", "#ffe9ec"], acentos=["#fff3e6", "#8fd3ff"], puntas=0.06),
    "menta":   dict(pelo=["#9a93ad", "#d3ccda", "#f0ecf2", "#ffffff"], acentos=["#e59ab4", "#8fd9bb"], puntas=0.02, mechas="#84d6b2"),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def suave(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def ruido(rng, w, h, cx, cy):
    """Manchas suaves de -1 a 1; angostas y largas (cx chico, cy grande) parecen hebras."""
    g = rng.random((round(h / cy) + 3, round(w / cx) + 3)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC)) * 2 - 1


def pintar(carpeta, colores):
    H = json.load(open(os.path.join(carpeta, "hoja.json"), encoding="utf-8"))
    ruta = os.path.join(carpeta, "horno.npz")
    z = {k: v.astype(np.float32) for k, v in np.load(ruta).items()} if os.path.exists(ruta) else None
    px, m, ve = H["px"], H["margen"], H["vista"]
    v = np.full((px, px), 0.45, np.float32)      # claros y oscuros
    mecha = np.zeros((px, px), np.float32)
    tipo = np.zeros((px, px), np.uint8)          # 0 pelo, 1 y 2 adornos
    nz = z["nz"] if z else np.zeros((px, px), np.float32)
    alto = z["alto"] if z else nz
    ao = np.asarray(Image.fromarray((np.clip(z["ao"], 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1)), np.float32) / 255 if z else nz + 0.45
    luz = 0.46 + 0.54 * np.clip(ao * 1.7, 0, 1) ** 0.6
    for n, p in H["piezas"].items():
        x0, y0, w, h = p["rect"]
        X0, Y0, W, L = x0 - m, y0 - m, w + 2 * m, h + 2 * m
        zona = np.s_[Y0:Y0 + L, X0:X0 + W]
        x = np.clip((np.arange(W) - m + 0.5) / w, 0, 1)[None, :]
        t = np.clip((np.arange(L) - m + 0.5) / h, 0, 1)[:, None]
        tira = p["tipo"] == "mechon"
        rng = np.random.default_rng(zlib.crc32(n.encode()))
        if p["acento"]:
            tipo[zona] = p["acento"]
            v[zona] = (0.54 + 0.14 * nz[zona] + 0.05 * ruido(rng, W, L, 9, 9)) * (0.45 + 0.55 * luz[zona])
            continue
        fina, media, ancha = ruido(rng, W, L, 2.4, 190), ruido(rng, W, L, 6, 240), ruido(rng, W, L, 15, 420)
        hebra = 0.42 * fina + 0.62 * media + 0.60 * ancha
        q = 0.47 + {0: 0.0, 1: -0.07, 2: 0.09}[p["tono"]] + 0.17 * hebra
        if tira:
            a = np.clip(x / ve, 0, 1) * 2 - 1                                # -1 y 1 = orillas de la cara de afuera
            fuera = x <= ve + 0.01
            q = q + np.where(fuera, 0.08 * (1 - np.abs(a) ** 2) - 0.15 * suave(0.72, 1.0, np.abs(a)), -0.20)
            q = q - 0.12 * (1 - suave(0.0, 0.20, t)) - 0.05 * suave(0.90, 1.0, t)
            q = q + 0.17 * np.exp(-((t - 0.40) / 0.10) ** 2) * np.clip(0.35 + 0.9 * media + 0.5 * fina, 0, 1) * fuera
        else:                                                                 # casco y chonguito: surcos entre gajos
            g = p.get("gajos", 0)
            if g:
                s = np.abs(np.sin(np.pi * x * g))
                q = q - 0.17 * (1 - suave(0.0, 0.45, s)) + 0.05 * s
        q = q + 0.30 * np.exp(-((nz[zona] - 0.66) / 0.17) ** 2) * np.clip(0.30 + 0.9 * media + 0.6 * fina, 0, 1)  # brillo de arriba
        v[zona] = q * luz[zona]
        mecha[zona] = suave(0.10, 0.45, ancha + 0.35 * media) * suave(0.15, -0.75, alto[zona]) * tira
    salen = []
    for nombre, c in colores.items():
        baja = suave(0.1, -1.2, alto)
        u = np.clip(v + c.get("puntas", 0) * baja, 0, 1)
        R = np.stack([rgb(k) for k in c["pelo"]])
        im = np.stack([np.interp(u, [0.12, 0.40, 0.62, 0.92], R[:, k]) for k in range(3)], -1)
        if c.get("mechas"):
            M = rgb(c["mechas"]) * (0.62 + 0.62 * u[..., None])
            im = im * (1 - 0.85 * mecha[..., None]) + np.clip(M, 0, 1) * 0.85 * mecha[..., None]
        for k, q in enumerate(c["acentos"], 1):
            b = rgb(q)
            f = np.clip(u[..., None] / 0.52, 0, 2)
            col = np.where(f < 1, b * (0.35 + 0.65 * f), b + (1 - b) * (f - 1) * 0.8)
            im = np.where((tipo == k)[..., None], col, im)
        ruta = os.path.join(carpeta, f"tex_{nombre}.png")
        Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(ruta)
        salen.append(ruta)
    return salen

