"""Paso 2: arma las 15 piezas R15 (más el pelo), les pinta el dibujo encima y escribe el GLB.

Uso: python 2_modelar.py carpeta        (lee carpeta/personaje.json)
Crea modelo.glb y atlas.png. Todo lo propio de cada personaje va en personaje.json, no aquí.
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from comun import CADERA, CODO, RODILLA, Dibujo

OUT = sys.argv[1]
D = Dibujo(os.path.join(OUT, "personaje.json"))
C = D.c
X = 1024  # lado de la textura
TOPE = 10742  # triángulos

T_, B_, P_, K_ = C["cuerpo"]["torso"], C["cuerpo"]["brazo"], C["cuerpo"]["pierna"], C["cabeza"]
PELO, OREJAS, NARIZ = C.get("pelo"), C.get("orejas"), C.get("nariz")
CARA, PLACAS, COLORES = C.get("cara", {}), C.get("placas", []), C.get("colores", {})
LADOS = K_.get("lados", "lisos")
color = lambda h: np.array([int(h[i : i + 2], 16) for i in (1, 3, 5)], float)
suave = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))


# ---------------------------------------------------------------- formas
def cerrar(V, F, centro=None):
    """Voltea las caras que miren hacia adentro (sirve para figuras convexas)."""
    V, F = np.array(V, float), np.array(F)
    c = V.mean(0) if centro is None else centro
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    mal = np.einsum("ij,ij->i", n, V[F].mean(1) - c) < 0
    F[mal] = F[mal][:, ::-1]
    return V[F]


def anillos(R, tapas=True):
    """Une una lista de anillos con el mismo número de puntos. Devuelve puntos y caras."""
    R = np.array(R, float)
    m, k = R.shape[:2]
    V, F = R.reshape(-1, 3), []
    for i in range(m - 1):
        for q in range(k):
            w = (q + 1) % k
            F += [(i * k + q, i * k + w, (i + 1) * k + w), (i * k + q, (i + 1) * k + w, (i + 1) * k + q)]
    if tapas:
        V = np.concatenate([V, [R[0].mean(0), R[-1].mean(0)]])
        F += [(m * k, (q + 1) % k, q) for q in range(k)] + [(m * k + 1, (m - 1) * k + q, (m - 1) * k + (q + 1) % k) for q in range(k)]
    return V, np.array(F)


def bloque(x0, x1, y0, y1, z0, z1, canto=0.045):
    """Caja con las 4 orillas verticales cortadas en diagonal."""
    c = canto
    o = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    return cerrar(*anillos([[(x, y, z) for x, y in o] for z in (z0, z1)]))


def rueda(x0, x1, z, r, n=16):
    """Cilindro acostado en la articulación: rellena el hueco al doblar."""
    a = np.arange(n) * 2 * np.pi / n
    return cerrar(*anillos([[(x, r * np.sin(q), z + r * np.cos(q)) for q in a] for x in (x0, x1)]))


def triangular(P):
    """Corta en triángulos un contorno cualquiera (método de las orejas)."""
    P = np.array(P, float)
    cruz = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    n = len(P)
    for i in range(n):
        for j in range(i + 2, n - (i == 0)):
            a, b, c, d = P[i], P[i + 1], P[j], P[(j + 1) % n]
            if cruz(a, b, c) * cruz(a, b, d) < 0 and cruz(c, d, a) * cruz(c, d, b) < 0:
                raise SystemExit(f"ERROR una placa tiene el contorno cruzado cerca de {a.tolist()}: revisa el orden de sus puntos")
    area = sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(len(P)))
    I, F = list(range(len(P))) if area > 0 else list(range(len(P)))[::-1], []
    while len(I) > 3:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if cruz(P[a], P[b], P[c]) <= 1e-9:
                continue
            if any(cruz(P[a], P[b], P[q]) >= 0 and cruz(P[b], P[c], P[q]) >= 0 and cruz(P[c], P[a], P[q]) >= 0 for q in I if q not in (a, b, c)):
                continue
            F.append((a, b, c))
            I.pop(k)
            break
        else:
            raise SystemExit("ERROR una placa tiene el contorno cruzado: revisa el orden de sus puntos")
    return P, F + [tuple(I)], area > 0


def placa(P, g0, g1, eje):
    """Contorno con grosor. eje 'y': puntos (x,z). eje 'x': puntos (y,z)."""
    P, F, al_reves = triangular(P)
    n = len(P)
    a3 = lambda g: np.stack([P[:, 0], np.full(n, g), P[:, 1]], -1) if eje == "y" else np.stack([np.full(n, g), P[:, 0], P[:, 1]], -1)
    V = np.concatenate([a3(g0), a3(g1)])
    Q = [(a, b, c) for a, b, c in F] + [(c + n, b + n, a + n) for a, b, c in F]
    for i in range(n):
        j = (i + 1) % n
        q = [(i + n, j, i), (i + n, j + n, j)]
        Q += q if al_reves else [t[::-1] for t in q]
    T = V[np.array(Q)]
    return T if eje == "y" else T[:, ::-1]


# Perfil de una cabeza sin personaje: altura, ancho, frente, atrás (fracciones) y qué tan cuadrada (2 = redonda).
PERFIL = np.array(K_.get("perfil") or [
    (0, .30, .82, .75, 2.2), (.015, .50, .90, .74, 2.2), (.04, .66, .955, .72, 2.3), (.08, .79, .985, .76, 2.4), (.13, .87, 1, .81, 2.5),
    (.2, .93, 1, .88, 2.6), (.3, .975, 1, .95, 2.8), (.42, 1, 1, 1, 3), (.6, 1, .985, 1, 3.2), (.75, .985, .96, 1, 3.4),
    (.86, .94, .90, .96, 3.3), (.94, .82, .76, .85, 3), (.985, .58, .5, .62, 2.6), (1, .3, .25, .35, 2.2)], float)  # fmt: skip
ZC = K_["menton"] + PERFIL[:, 0] * (K_["alto"] - K_["menton"])


def anillo(fi, a, yf, yb, e):
    """Puntos de un óvalo cuadrado. fi = 0 al frente, positivo hacia X."""
    s, c, m = np.sin(fi), np.cos(fi), (yf + yb) / 2
    return a * np.sign(s) * np.abs(s) ** (2 / e), m - np.sign(c) * (yb - yf) / 2 * np.abs(c) ** (2 / e)


def cabeza_xy(fi, z):
    f = [np.interp(z, ZC, PERFIL[:, k]) for k in (1, 2, 3, 4)]
    return anillo(fi, f[0] * K_["ancho"], -f[1] * K_["frente"], f[2] * K_["atras"], f[3])


# Largo por la piel desde el centro de la cara (s), medido a media cabeza.
_fi = np.linspace(0, np.pi, 721)
_x, _y = cabeza_xy(_fi, K_["menton"] + 0.45 * (K_["alto"] - K_["menton"]))
_s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(_x), np.diff(_y)))])
SM = _s[-1]
fi_a_s = lambda fi: np.interp(np.abs(fi), _fi, _s) * np.sign(fi)

# ---------------------------------------------------------------- textura
zpelo = [r[0] for r in PELO["base"]] + [q for m in PELO["mechones"] for q in (m["base"][2], m["punta"][2])] if PELO else [4, 5]
yp = [abs(q) for r in PELO["base"] for q in r[2:4]] + [abs(m["punta"][1]) for m in PELO["mechones"]] if PELO else [1]
xp = [r[1] for r in PELO["base"]] + [abs(m["punta"][0]) for m in PELO["mechones"]] if PELO else [1]
hb, hs = B_["x"][1] + 0.03, max(P_["punta"], B_["fondo"], T_["fondo"], *[abs(v) for p in PLACAS if p["eje"] == "x" for v, _ in p["puntos"]], 0) + 0.05
hc, hd = K_["ancho"] + (OREJAS or {}).get("sale", 0) + 0.06, max(K_["frente"], K_["atras"]) + 0.12
FILAS = [
    [("cuerpo", v, -h, h, 0, 4.12) for v, h in (("F", hb), ("B", hb), ("R", hs), ("L", hs))],
    [("tira", "", -SM, SM, ZC[0], ZC[-1])] + [("cabeza", v, -h, h, ZC[0], ZC[-1]) for v, h in (("F", hc), ("R", hd), ("L", hd))],
]
if PELO:
    FILAS.append([("pelo", v, -h - 0.05, h + 0.05, min(zpelo) - 0.05, max(zpelo) + 0.05) for v, h in (("F", max(xp)), ("B", max(xp)), ("R", max(yp)), ("L", max(yp)))])
esc = [(X - 4 - 6 * len(f)) / sum(t[3] - t[2] for t in f) for f in FILAS]
alto = sum(e * (f[0][5] - f[0][4]) + 6 for e, f in zip(esc, FILAS))
esc = [e * min(1, (X - 24 - 6 * len(FILAS)) / alto) for e in esc]


def rellenar(rgb, ok):
    """Los píxeles que no sirven toman el color de los vecinos que sí."""
    if ok.all() or not ok.any():
        return rgb
    rgb, ok = rgb.copy(), ok.copy()
    for _ in range(8):  # cerca de la orilla, el color exacto del vecino
        s, n = np.zeros(rgb.shape), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q = np.roll(ok, (dy, dx), (0, 1))
            s += np.roll(rgb, (dy, dx), (0, 1)) * q[..., None]
            n += q
        nuevo = (n > 0) & ~ok
        rgb[nuevo] = s[nuevo] / n[nuevo][:, None]
        ok |= nuevo
    if ok.all():
        return rgb
    # lejos de la orilla: el mismo relleno en una copia de la mitad de tamaño (rápido)
    H, W = ok.shape
    g = np.pad(np.where(ok[..., None], rgb, 0), ((0, H % 2), (0, W % 2), (0, 0)))
    k = np.pad(ok.astype(float), ((0, H % 2), (0, W % 2)))
    junta = lambda q: q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]
    g, k = junta(g), junta(k)
    chico = rellenar(g / np.maximum(k, 1)[..., None], k > 0)
    rgb[~ok] = np.repeat(np.repeat(chico, 2, 0), 2, 1)[:H, :W][~ok]
    return rgb


def adentro(m, k):
    for _ in range(k):
        m = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)
    return m


yy, xx = np.mgrid[0 : D.a.shape[0], 0 : D.a.shape[1]]
ZP = (D.piso - yy) / D.S
HP = {v: (xx - D.centro[v]) / D.S * (1 if v in "FL" else -1) for v in D.centro}
FIG = adentro(~D.fondo, 2)
ES_PELO = np.zeros(FIG.shape, bool)
for h in (PELO or {}).get("colores", []):
    ES_PELO |= np.abs(D.a - color(h)).max(2) < PELO.get("tolerancia", 45)


def fuente(cl, v):
    """Dibujo de una vista con lo que no toca (fondo, otras piezas) ya rellenado."""
    ok = FIG.copy()
    if cl == "cuerpo":
        ok &= ZP < 4.0
        for x0, x1, z0, z1 in C.get("tapar_cuerpo", {}).get(v, []):
            ok &= ~((HP[v] > x0) & (HP[v] < x1) & (ZP > z0) & (ZP < z1))
    elif cl == "pelo":
        cara = (np.abs(HP[v]) < K_["ancho"] * 0.86) & (ZP < PELO.get("frente", K_["alto"])) if v == "F" else (HP[v] < -K_["frente"] * 0.35) & (ZP < PELO.get("frente", K_["alto"])) if v in "RL" else np.zeros_like(ok)
        ok &= adentro(ES_PELO, 1) & ~cara & (ZP > min(zpelo) - 0.1)
    elif cl == "tira":
        ok &= (ZP > K_["menton"] + 0.02) & (ZP < K_["alto"] - 0.05)
        if v in "RL" and LADOS == "lisos":  # el pelo de los lados es otra pieza
            ok &= adentro(~ES_PELO, 2)
        if v == "F":
            ok &= np.abs(HP[v]) < K_["ancho"] * 0.93
        elif v in "RL" and OREJAS:
            ok &= ~((HP[v] > OREJAS["y"][0] - 0.03) & (HP[v] < OREJAS["y"][1] + 0.03) & (ZP > OREJAS["z"][0] - 0.03) & (ZP < OREJAS["z"][1] + 0.03))
        for x0, x1, z0, z1 in CARA.get("tapar", {}).get(v, []):
            ok &= ~((HP[v] > x0) & (HP[v] < x1) & (ZP > z0) & (ZP < z1))
    h0, h1, z0, z1 = {"cuerpo": (-2.4, 2.4, -0.1, 4.2), "pelo": (-2.4, 2.4, min(zpelo) - 0.2, max(zpelo) + 0.2)}.get(cl, (-1.2, 1.2, ZC[0] - 0.15, ZC[-1] + 0.15))
    if v in "RL":
        h0, h1 = -max(hs, max(yp) + 0.1), max(hs, max(yp) + 0.1)
    x0, x1, y0, y1 = D.zona(v, h0, h1, z0, z1)
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(D.a.shape[1], x1), min(D.a.shape[0], y1)
    # Otra vista del dibujo puede caer en el recorte: se quita.
    ok &= (xx >= D.columnas[v][0]) & (xx < D.columnas[v][1])
    return rellenar(D.a[y0:y1, x0:x1], ok[y0:y1, x0:x1]), x0, y0


FU = {}


def tomar(cl, v, h, z):
    """Color del dibujo en un punto (en studs), con los píxeles mezclados."""
    if (cl, v) not in FU:
        FU[cl, v] = fuente(cl, v)
    I, x0, y0 = FU[cl, v]
    px, py = D.px(v, h, z)
    px, py = np.clip(px - x0 - 0.5, 0, I.shape[1] - 1.01), np.clip(py - y0 - 0.5, 0, I.shape[0] - 1.01)
    i, j = px.astype(int), py.astype(int)
    f, g = (px - i)[..., None], (py - j)[..., None]
    return (I[j, i] * (1 - f) + I[j, i + 1] * f) * (1 - g) + (I[j + 1, i] * (1 - f) + I[j + 1, i + 1] * f) * g


def tira_cabeza(S, Z):
    """La cabeza se pinta como una sola tira que da la vuelta: así no hay costuras entre vistas."""
    fi = np.interp(np.abs(S), _s, _fi) * np.sign(S)
    x, y = cabeza_xy(fi, Z)
    # Hacia dónde mira la piel en cada punto: 0 frente, 90 lado, 180 nuca.
    d = 1e-3
    xa, ya = cabeza_xy(np.abs(fi) + d, np.full_like(Z, ZC[7]))
    xb, yb = cabeza_xy(np.abs(fi) - d, np.full_like(Z, ZC[7]))
    ang = np.degrees(np.arctan2(ya - yb, xa - xb))
    lado = np.where((S < 0)[..., None], tomar("tira", "R", y, Z), tomar("tira", "L", y, Z))
    if LADOS == "lisos":
        # Cada fila toma el color de piel de su lado: el dibujo de lado casi nunca casa con el de frente.
        for sg in (-1, 1):
            zona = (S[0] * sg > SM * 0.42) & (S[0] * sg < SM * 0.62)
            fila = np.median(lado[:, zona], axis=1)
            k = max(3, len(fila) // 8) | 1
            fila = np.stack([np.convolve(np.pad(fila[:, c], k // 2, "edge"), np.ones(k) / k, "valid") for c in range(3)], -1)
            m = S[0] * sg >= 0
            lado[:, m] = fila[:, None]
    w1, w2 = suave((ang - 30) / 35)[..., None], suave((ang - 115) / 30)[..., None]
    im = tomar("tira", "F", x, Z) * (1 - w1) + lado * w1
    im = im * (1 - w2) + tomar("tira", "B", x, Z) * w2
    # Retoques: cejas, pómulos, ojeras… x = distancia por la piel desde el centro de la cara.
    E, (nh, nw) = 4, S.shape
    mx, mz = nw // 2, nh // 2
    ex, ez = float(1 / (S[0, mx + 1] - S[0, mx])), float(1 / (Z[mz, 0] - Z[mz + 1, 0]))  # píxeles por stud
    sx, sz = S[0, mx] - mx / ex, Z[mz, 0] + mz / ez  # orilla izquierda y de arriba
    for t in CARA.get("trazos", []):
        capa = Image.new("L", (nw * E, nh * E), 0)
        dib = ImageDraw.Draw(capa)
        for sg in (1, -1) if t.get("espejo", True) else (1,):
            pts = [((sg * px - sx) * ex * E, (sz - pz) * ez * E) for px, pz in t["puntos"]]
            if "grosor" in t:  # línea que se afina: grueso al inicio, fino al final
                g0, g1 = t["grosor"] if isinstance(t["grosor"], list) else (t["grosor"],) * 2
                for i in range(len(pts) - 1):
                    for k in range(24):
                        f = k / 24
                        r = (g0 + (g1 - g0) * (i + f) / (len(pts) - 1)) / 2 * ex * E
                        cx, cy = [pts[i][q] + (pts[i + 1][q] - pts[i][q]) * f for q in (0, 1)]
                        dib.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
            else:
                dib.polygon(pts, fill=255)
        m = np.asarray(capa.filter(ImageFilter.GaussianBlur(t.get("difuso", 0.004) * ex * E)).resize((nw, nh), Image.LANCZOS)) / 255.0
        m = m[..., None] * t.get("fuerza", 1)
        im = im * (1 - m * (1 - color(t["color"]) / 255)) if t.get("modo") == "sombra" else im * (1 - m) + color(t["color"]) * m
    return im


ATLAS, LUGAR = Image.new("RGB", (X, X), (60, 60, 60)), {}
cy = 2
for f, e in zip(FILAS, esc):
    cx = 2
    for cl, v, h0, h1, z0, z1 in f:
        w, a = int((h1 - h0) * e), int((z1 - z0) * e)
        # 2 píxeles de margen para que no se mezcle con el cuadro de al lado
        h = h0 + (np.arange(-2, w + 2) + 0.5) / w * (h1 - h0)
        z = z1 - (np.arange(-2, a + 2) + 0.5) / a * (z1 - z0)
        h, z = np.meshgrid(h, z)
        im = tira_cabeza(np.clip(h, -SM, SM), np.clip(z, ZC[0], ZC[-1])) if cl == "tira" else tomar(cl, v, h, z)
        ATLAS.paste(Image.fromarray(im.clip(0, 255).astype("uint8")), (cx, cy))
        LUGAR[cl, v] = (h0, h1, z0, z1, cx + 2, cy + 2, w, a)
        cx += w + 5
    cy += int((f[0][5] - f[0][4]) * e) + 6
LISOS, dib = {}, ImageDraw.Draw(ATLAS)


def liso(c):
    """Cuadrito de color liso; devuelve su lugar en la textura."""
    if c not in LISOS:
        LISOS[c] = i = len(LISOS)
        assert i < 63, "demasiados colores lisos"
        dib.rectangle((2 + i * 16, X - 18, 17 + i * 16, X - 3), fill=c)
    return [(2 + LISOS[c] * 16 + 8) / X, (X - 10) / X]


def uv(cl, v, h, z):
    h0, h1, z0, z1, cx, cy, w, a = LUGAR[cl, v]
    return np.stack([(cx + np.clip((h - h0) / (h1 - h0), 0.002, 0.998) * w) / X, (cy + np.clip((z1 - z) / (z1 - z0), 0.002, 0.998) * a) / X], -1)


# ---------------------------------------------------------------- piezas
PIEZAS = {}


def meter(parte, T, N, U):
    PIEZAS.setdefault(parte, []).append((T, N, U))


def normales(T):
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    l = np.linalg.norm(n, axis=1)
    return T[l > 1e-9], n[l > 1e-9] / l[l > 1e-9][:, None]


def pintar(parte, T, lim=None, cl="cuerpo", dentro=None, caja=None, solo_lado=None):
    """Cada cara toma el dibujo de la vista que la mira de frente."""
    T, n = normales(T)
    U = np.zeros((len(T), 3, 2))
    z0, z1 = lim or (T[..., 2].min(), T[..., 2].max())
    x0, x1, y0, y1 = caja or (T[..., 0].min(), T[..., 0].max(), T[..., 1].min(), T[..., 1].max())
    g = 0.035  # un poco hacia adentro, para no agarrar la línea negra de la orilla
    for i, (t, (nx, ny, nz)) in enumerate(zip(T, n)):
        cx, z = t[:, 0].mean(), np.clip(t[:, 2], z0 + g, z1 - g)
        x, y = np.clip(t[:, 0], x0 + g, x1 - g), np.clip(t[:, 1], y0 + g, y1 - g)
        if solo_lado and abs(nx) < 0.5:
            U[i] = liso(solo_lado)
        elif dentro and abs(ny) < 0.4:
            U[i] = liso(dentro)
        elif abs(nz) > 0.8 and parte.endswith("UpperArm"):  # arriba del hombro: el dibujo del frente se dobla
            U[i] = uv(cl, "F", x, z1 - g - 0.4 * (t[:, 1] - y0))
        elif abs(nz) > 0.8 or abs(ny) >= 0.4 or (abs(nx) >= 0.5 and "Torso" in parte):
            v = "B" if ny >= 0.4 and cl == "cuerpo" else "F"
            U[i] = uv(cl, v, np.full(3, np.sign(cx) * (x1 - 0.1)) if abs(nx) >= 0.5 else x, z)
        else:
            U[i] = uv(cl, "L" if cx > 0 else "R", y, z)
    meter(parte, T, np.repeat(n[:, None], 3, 1), U)


tw, tf, ci = T_["ancho"], T_["fondo"], T_["cintura"]
TT = 3.98 if K_["menton"] < 4.05 else 4.0
pintar("UpperTorso", bloque(-tw, tw, -tf, tf, ci - 0.08, TT), (ci, TT))
pintar("LowerTorso", bloque(-tw - 0.005, tw + 0.005, -tf - 0.005, tf + 0.005, CADERA, ci), (CADERA, ci))
(b0, b1), bf, mu = B_["x"], B_["fondo"], B_["muneca"]
(p0, p1), pf, to = P_["x"], P_["fondo"], P_["tobillo"]
for lado, sg in (("Right", -1), ("Left", 1)):  # la derecha del personaje está a la izquierda de la imagen
    X_ = lambda a, b: sorted((sg * a, sg * b))
    # Las ruedas van apenas más angostas que la caja, para que no parpadeen dos caras en el mismo lugar.
    cb = (*X_(b0, b1), -bf, bf)
    pintar(lado + "UpperArm", bloque(*cb, CODO, 4.0), (CODO, 4.0))
    pintar(lado + "UpperArm", rueda(*X_(b0 + 0.02, b1 - 0.02), CODO, bf * 0.985), (CODO, 4.0), caja=cb)
    pintar(lado + "LowerArm", bloque(*cb, mu, CODO), (mu, CODO))
    pintar(lado + "LowerArm", rueda(*X_(b0 + 0.03, b1 - 0.03), CODO, bf * 0.97), (mu, CODO), caja=cb)
    pintar(lado + "Hand", bloque(*X_(b0 - 0.005, b1 + 0.005), -bf - 0.005, bf + 0.005, 2.0, mu + 0.01), (2.0, mu))
    cp = (*X_(p0, p1), -pf, pf)
    pintar(lado + "UpperLeg", bloque(*cp, RODILLA, CADERA + 0.02), (RODILLA, CADERA))
    pintar(lado + "UpperLeg", rueda(*X_(p0 + 0.02, p1 - 0.02), CADERA, pf * 0.96), (RODILLA, CADERA), caja=cp)
    pintar(lado + "UpperLeg", rueda(*X_(p0 + 0.02, p1 - 0.02), RODILLA, pf * 0.985), (RODILLA, CADERA), caja=cp)
    pintar(lado + "LowerLeg", bloque(*cp, to, RODILLA), (to, RODILLA))
    pintar(lado + "LowerLeg", rueda(*X_(p0 + 0.03, p1 - 0.03), RODILLA, pf * 0.97), (to, RODILLA), caja=cp)
    pu = P_["punta"]
    pie = [(pf, 0), (pf, to + 0.01), (-pf, to + 0.01), (-(pf + (pu - pf) * 0.6), to * 0.72), (-pu, to * 0.3), (-pu, 0)] if pu > pf + 0.02 else [(pf, 0), (pf, to + 0.01), (-pf, to + 0.01), (-pf, 0)]
    pintar(lado + "Foot", placa(pie, *X_(p0, p1), "x"), (0, to))

for q in PLACAS:
    for sg in (1, -1) if q.get("espejo") else (1,):
        parte = q["parte"]
        if sg < 0:
            parte = parte.replace("Left", "#").replace("Right", "Left").replace("#", "Right")
        if q["eje"] == "y":
            T = placa([(sg * a, b) for a, b in q["puntos"]], *q["grosor"], "y")
        else:
            T = placa(q["puntos"], *sorted(sg * a for a in q["grosor"]), "x")
        pintar(parte, T, cl="cabeza" if parte == "Head" else "cuerpo", dentro=q.get("canto"))


def lisas(V, F):
    """Normales suaves: la luz pasa de una cara a otra sin escalón."""
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    mal = np.einsum("ij,ij->i", fn, V[F].mean(1) - V.mean(0)).sum() < 0
    if mal:
        F, fn = F[:, ::-1], -fn
    N = np.zeros_like(V)
    for q in range(3):
        np.add.at(N, F[:, q], fn)
    return F, N / (np.linalg.norm(N, axis=1)[:, None] + 1e-9)


# Cabeza
FI = np.radians([0, 11, 22, 32, 41, 50, 60, 72, 90, 108, 125, 145, 163, 180])
FI = np.concatenate([FI, -FI[-2:0:-1]])
R = []
for z in ZC:
    x, y = cabeza_xy(FI, z)
    R.append(np.stack([x, y, np.full(len(FI), z)], -1))
V, F = anillos(R)
F, N = lisas(V, F)
k, U = len(FI), np.zeros((len(F), 3, 2))
for i, f in enumerate(F):
    a = np.array([FI[q % k] if q < k * len(ZC) else np.nan for q in f])
    z = V[f, 2]
    centro = np.isnan(a)
    if centro.any():
        a[centro] = a[~centro].mean() if np.ptp(a[~centro]) < np.pi else np.pi
    if a.max() - a.min() > np.pi:  # la costura queda en la nuca
        a[a > np.pi - 1e-6] = -np.pi
    U[i] = uv("tira", "", fi_a_s(a), z)
meter("Head", V[F], N[F], U)
piel = np.median(np.asarray(ATLAS).astype(float)[LUGAR["tira", ""][5] : LUGAR["tira", ""][5] + LUGAR["tira", ""][7], LUGAR["tira", ""][4] : LUGAR["tira", ""][4] + LUGAR["tira", ""][6]].reshape(-1, 3), 0)
a_hex = lambda c: "#%02x%02x%02x" % tuple(int(max(0, min(255, q))) for q in c)
cw, cf = K_.get("cuello", [K_["ancho"] * 0.64, K_["atras"] * 0.7])
T, n = normales(bloque(-cw, cw, -cf * 0.6, cf, min(3.95, K_["menton"] - 0.05), K_["menton"] + 0.3, 0.09))
meter("Head", T, np.repeat(n[:, None], 3, 1), np.tile(liso(COLORES.get("cuello") or a_hex(piel * 0.78)), (len(T), 3, 1)))
if OREJAS:
    (y0, y1), (z0, z1), a = OREJAS["y"], OREJAS["z"], np.arange(10) * np.pi / 5
    for sg in (-1, 1):
        ov = lambda x, r: [(sg * x, (y0 + y1) / 2 + (y1 - y0) / 2 * r * np.sin(q), (z0 + z1) / 2 + (z1 - z0) / 2 * r * np.cos(q)) for q in a]
        w = K_["ancho"]
        pintar("Head", cerrar(*anillos([ov(w - 0.1, 0.75), ov(w + OREJAS["sale"] * 0.6, 1), ov(w + OREJAS["sale"], 0.86)])), cl="cabeza", solo_lado=a_hex(piel * 0.94))
if NARIZ:
    (z0, z1), w, sale = NARIZ["z"], NARIZ["ancho"] / 2, NARIZ["sale"]
    h = z1 - z0

    def piel_y(x, z):
        q = np.linspace(0, np.pi / 2, 90)
        xs, ys = cabeza_xy(q, z)
        return float(np.interp(abs(x), xs, ys)) + 0.005

    P = [(0, z1), (-w / 2, z0 + h * 0.57), (w / 2, z0 + h * 0.57), (0, z0 + h * 0.31), (-w, z0 + h * 0.11), (w, z0 + h * 0.11), (0, z0), (-w / 2, z0 + h * 0.15), (w / 2, z0 + h * 0.15)]
    fuera = [0, 0, 0, 1, 0, 0, 0, 0.55, 0.55]
    V = np.array([(x, piel_y(x, z) - sale * f, z) for (x, z), f in zip(P, fuera)])
    F = np.array([(0, 1, 3), (0, 3, 2), (1, 4, 7), (1, 7, 3), (2, 3, 8), (2, 8, 5), (4, 6, 7), (5, 8, 6), (3, 7, 6), (3, 6, 8)])
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    F[fn[:, 1] > 0] = F[fn[:, 1] > 0][:, ::-1]
    N = np.zeros_like(V)
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    for q in range(3):
        np.add.at(N, F[:, q], fn)
    N = N / np.linalg.norm(N, axis=1)[:, None] + [0, -1.2, 0]
    N /= np.linalg.norm(N, axis=1)[:, None]
    xs, _ = cabeza_xy(_fi[:361], ZC[7])
    U = uv("tira", "", np.interp(np.abs(V[:, 0]), xs, _s[:361]) * np.sign(V[:, 0]), V[:, 2])
    meter("Head", V[F], N[F], U[F])

# Pelo: un volumen de base y mechones de 5 lados que terminan en punta
if PELO:

    def peinar(V, F):
        F, N = lisas(V, F)
        T, fuera = V[F], V - np.array([0, 0, (min(zpelo) + max(zpelo)) / 2 - 0.2])
        N = N + 0.5 * fuera / (np.linalg.norm(fuera, axis=1)[:, None] + 1e-9)  # brilla mechón por mechón
        N /= np.linalg.norm(N, axis=1)[:, None]
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        U = np.zeros((len(T), 3, 2))
        for i, t in enumerate(T):
            cx = t[:, 0].mean()
            if abs(n[i, 1]) * (2.2 if abs(cx) < K_["ancho"] * 0.85 else 1) >= abs(n[i, 0]):
                U[i] = uv("pelo", "F" if n[i, 1] < 0 else "B", t[:, 0], t[:, 2])
            else:
                U[i] = uv("pelo", "L" if n[i, 0] > 0 else "R", t[:, 1], t[:, 2])
        meter("Pelo", T, N[F], U)

    R = []
    for z, a, yf, yb, e in PELO["base"]:
        x, y = anillo(np.radians(np.arange(0, 360, 20)), a, yf, yb, e)
        R.append(np.stack([x, y, np.full(len(x), z)], -1))
    peinar(*anillos(R))
    uni = lambda v: v / np.linalg.norm(v)
    FORMA = np.array([(-0.5, 0), (-0.05, 0.3), (0.13, 0.3), (0.5, 0), (0, -0.24)])
    CENTRO = np.array(PELO.get("centro", [0, 0.06, (min(zpelo) + max(zpelo)) / 2 - 0.3]))
    for m in PELO["mechones"]:
        for sg in (1, -1) if m.get("espejo") else (1,):
            b, t = np.array(m["base"], float) * [sg, 1, 1], np.array(m["punta"], float) * [sg, 1, 1]
            d, L = uni(t - b), np.linalg.norm(t - b)
            r = b - CENTRO
            f = uni(r - (r @ d) * d)
            ctl = b + d * L * 0.45 + f * L * m.get("curva", 0.12) * 1.25
            R = []
            for q, e in ((0, 0.45), (0.34, 1), (0.68, 0.6)):
                c = (1 - q) ** 2 * b + 2 * q * (1 - q) * ctl + q * q * t
                dd = uni(2 * (1 - q) * (ctl - b) + 2 * q * (t - ctl))
                l = uni(np.cross(f, dd))
                R.append([c + (l * x + np.cross(dd, l) * y * m.get("grueso", 1)) * m["ancho"] * e for x, y in FORMA])
            V, F = anillos(R, False)
            V = np.concatenate([V, [t]])
            F = np.concatenate([F, [(10 + i, 10 + (i + 1) % 5, 15) for i in range(5)]])
            peinar(V, F)

# ---------------------------------------------------------------- revisión y archivo GLB
CENTRO_R = {"Head": (0, 4.586), "UpperTorso": (0, 3.2), "LowerTorso": (0, 2.2), "UpperArm": (1.5, 3.369), "LowerArm": (1.5, 2.776), "Hand": (1.5, 2.15), "UpperLeg": (0.5, 1.579), "LowerLeg": (0.5, 0.799), "Foot": (0.5, 0.15)}
NOMBRES = {"Head", "UpperTorso", "LowerTorso"} | {l + q for l in ("Left", "Right") for q in CENTRO_R if q not in ("Head", "UpperTorso", "LowerTorso")}
assert set(PIEZAS) - {"Pelo"} == NOMBRES, f"piezas de más o de menos: {set(PIEZAS) ^ NOMBRES}"
blob, acc, bv, mallas, nodos, total = b"", [], [], [], [], 0


def agregar(arr, destino, tipo, ct, rango=False):
    global blob
    blob += b"\0" * (-len(blob) % 4)
    bv.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes, "target": destino})
    blob += arr.tobytes()
    q = {"bufferView": len(bv) - 1, "componentType": ct, "count": len(arr), "type": tipo}
    if rango:
        q.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
    acc.append(q)
    return len(acc) - 1


giro = lambda q: np.stack([q[..., 0], q[..., 2], -q[..., 1]], -1)  # en GLB la altura es Y y el frente es +Z
malas = []
for parte, l in sorted(PIEZAS.items()):
    T, N, U = [np.concatenate([x[i] for x in l]) for i in range(3)]
    P, N, U = giro(T).reshape(-1, 3), giro(N).reshape(-1, 3), U.reshape(-1, 2)
    c = (P.max(0) + P.min(0)) / 2
    if parte != "Pelo":
        x, z = CENTRO_R[parte.replace("Left", "").replace("Right", "")]
        lejos = np.linalg.norm(c - np.array([x if parte.startswith("Left") else -x, z, 0]))
        if lejos > 0.6:
            malas.append(f"{parte} a {lejos:.2f} studs")
    W, ix = np.unique(np.round(np.concatenate([P - c, N, U], 1), 5), axis=0, return_inverse=True)
    W, total = W.astype("<f4"), total + len(T)
    at = {"POSITION": agregar(W[:, :3].copy(), 34962, "VEC3", 5126, True), "NORMAL": agregar(W[:, 3:6].copy(), 34962, "VEC3", 5126), "TEXCOORD_0": agregar(W[:, 6:].copy(), 34962, "VEC2", 5126)}
    mallas.append({"name": parte, "primitives": [{"attributes": at, "indices": agregar(ix.reshape(-1).astype("<u4"), 34963, "SCALAR", 5125), "material": 0}]})
    nodos.append({"name": parte, "mesh": len(mallas) - 1, "translation": c.tolist()})
ATLAS.save(os.path.join(OUT, "atlas.png"))
b = io.BytesIO()
ATLAS.save(b, "PNG")
blob += b"\0" * (-len(blob) % 4)
bv.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(b.getvalue())})
blob += b.getvalue()
blob += b"\0" * (-len(blob) % 4)
nodos.append({"name": C["nombre"], "children": list(range(len(nodos)))})
js = json.dumps({
    "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [len(nodos) - 1]}], "nodes": nodos, "meshes": mallas, "accessors": acc,
    "bufferViews": bv, "buffers": [{"byteLength": len(blob)}],
    "materials": [{"name": "Dibujo", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
    "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9729}],
    "images": [{"bufferView": len(bv) - 1, "mimeType": "image/png"}],
}).encode()  # fmt: skip
js += b" " * (-len(js) % 4)
with open(os.path.join(OUT, "modelo.glb"), "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x4E4942) + blob)
print(f"TOTAL {total} triángulos, {len(mallas)} piezas, textura {X}x{X}")
if total > TOPE:
    malas.append(f"{total} triángulos: el tope es {TOPE}")
if malas:
    sys.exit("ERROR " + "; ".join(malas))
