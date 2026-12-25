"""Convierte la lista de mechones de un peinado en superficies cerradas hechas de cuadros que siguen el pelo.

Todo en studs, con el centro de la cabeza en el origen. Frente = -Y, arriba = +Z.
Solo usa Python normal, para que también corra dentro de Blender.
Cada pieza es una pila de anillos; un anillo de 1 punto es una punta.
"""
import json
import math


# ------------------------------------------------------------------ cuentas con puntos
def mas(a, b, k=1.0):
    return (a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k)


def por(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def pto(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cruz(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def uni(a):
    n = math.sqrt(pto(a, a)) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


def sm(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)


def espejo(p):
    return (-p[0], p[1], p[2])


# ------------------------------------------------------------------ un mechón: cinta aplanada que sigue una curva
class Mechon:
    """La curva pasa por todos los 'puntos'; 'anchos' es la mitad del ancho en cada uno."""

    def __init__(self, m, cx=0.05):
        self.m = m
        P = [tuple(p) for p in m["puntos"]]
        W = m["anchos"]
        Q = [mas(por(P[0], 2), P[1], -1)] + P + [mas(por(P[-1], 2), P[-2], -1)]
        V = [2 * W[0] - W[1]] + list(W) + [2 * W[-1] - W[-2]]
        G = [tuple(p) for p in m.get("guia", [])]  # centro de una coleta: un punto por cada punto del mechón
        G = [mas(por(G[0], 2), G[1], -1)] + G + [mas(por(G[-1], 2), G[-2], -1)] if G else G
        self.f, self.w, self.s, self.g = [], [], [0.0], []
        for i in range(1, len(Q) - 2):
            for j in range(20):
                t = j / 20
                c = (-t + 2 * t * t - t ** 3, 2 - 5 * t * t + 3 * t ** 3, t + 4 * t * t - 3 * t ** 3, -t * t + t ** 3)
                self.f.append(tuple(0.5 * sum(c[k] * Q[i - 1 + k][e] for k in range(4)) for e in range(3)))
                self.w.append(0.5 * sum(c[k] * V[i - 1 + k] for k in range(4)))
                if G:
                    self.g.append(tuple(0.5 * sum(c[k] * G[i - 1 + k][e] for k in range(4)) for e in range(3)))
        self.f.append(P[-1])
        self.g.append(G[-2] if G else None)
        self.w.append(W[-1])
        for a, b in zip(self.f, self.f[1:]):
            d = mas(b, a, -1)
            self.s.append(self.s[-1] + math.sqrt(pto(d, d)))
        self.largo = self.s[-1]
        self.cx = cx

    def _en(self, t):
        x = max(0.0, min(1.0, t)) * self.largo
        lo, hi = 0, len(self.s) - 1
        while hi - lo > 1:
            md = (lo + hi) // 2
            lo, hi = (md, hi) if self.s[md] <= x else (lo, md)
        g = (x - self.s[lo]) / ((self.s[hi] - self.s[lo]) or 1.0)
        self.cerca = lo
        return mas(por(self.f[lo], 1 - g), self.f[hi], g), self.w[lo] * (1 - g) + self.w[hi] * g

    def ancho(self, t):
        """Mitad del ancho ya afinado en la raíz y en la punta."""
        m = self.m
        w = self._en(t)[1]
        w *= m.get("raiz", 0.5) + (1 - m.get("raiz", 0.5)) * sm(0, 0.22, t)
        q = m.get("punta", 0.5)
        if t > q:
            w *= max(0.0, 1 - ((t - q) / (1 - q)) ** m.get("filo", 1.8))
        return w

    def marco(self, t):
        p = self._en(t)[0]
        T = uni(mas(self._en(t + 0.015)[0], self._en(t - 0.015)[0], -1))
        c = self.m.get("centro") or (0.0, self.cx, min(p[2], 0.10))
        if "eje" in self.m:  # rizos y coletas: la cara de afuera mira hacia afuera de su propio eje, no de la cabeza
            c = (self.m["eje"][0], self.m["eje"][1], p[2])
        if "guia" in self.m:
            self._en(t)
            c = self.g[self.cerca]
        N = mas(p, c, -1)
        N = uni(mas(N, T, -pto(N, T)))
        B = cruz(T, N)
        g = self.m.get("giro", 0.0) * t + self.m.get("giro0", 0.0)
        if g:
            N, B = mas(por(N, math.cos(g)), B, math.sin(g)), mas(por(B, math.cos(g)), N, -math.sin(g))
        return p, N, B

    def punto(self, t, a, afuera=True, hebras=0):
        """a: de -1 (una orilla) a 1 (la otra). hebras: surquitos a lo largo, solo para la versión con detalle."""
        p, N, B = self.marco(t)
        w = self.ancho(t)
        wm = max(self.m["anchos"])
        g = self.m["grueso"] * (0.30 + 0.70 * min(1.0, w / wm)) * (1 - 0.92 * sm(0.88, 1.0, t))  # la punta también se adelgaza
        if afuera:
            h = 1 - abs(a) ** 2.3
            if hebras:
                h += 0.20 * (1 - abs(a) ** 6) * math.cos(math.pi * (a + 1) * hebras) * min(1.0, w / wm) * sm(0.05, 0.35, t)
        else:
            h = -0.45 * (1 - a * a)
        return mas(mas(p, B, a * w), N, h * g - self.m.get("comba", 0.5) * (a * w) ** 2)


PERFILES = {  # cómo se corta cada mechón a lo ancho en la malla del juego: (a, por afuera)
    "6": ((-1, 1), (-0.42, 1), (0.42, 1), (1, 1), (0.45, 0), (-0.45, 0)),
    "5": ((-1, 1), (-0.40, 1), (0.40, 1), (1, 1), (0, 0)),
    "4": ((-1, 1), (0, 1), (1, 1), (0, 0)),
}


def anillos_mechon(m):
    """Anillos para la malla del juego: 'filas' tramos a lo largo; raíz y punta terminan en un punto."""
    c, n = Mechon(m), m["filas"]
    out = [[c._en(0)[0]]]
    for k in range(1, n):
        out.append([c.punto(k / n, a, bool(f)) for a, f in PERFILES[m.get("perfil", "6")]])
    return out + [[c._en(1)[0]]]


# ------------------------------------------------------------------ casco: cada mitad se peina hacia su chonguito
def base(c, d, sale=0.0):
    """Punto de la superficie del cabello en la dirección d (vector unitario desde el centro de la cabeza)."""
    k = c["casco"]
    ry = k["frente"] if d[1] < 0 else k["atras"]
    return ((k["ancho"] + sale) * d[0], (ry + sale) * d[1] + k["corre"] * max(0.0, d[2]), k["sube"] + (k["alto"] + sale) * d[2])


def direc(fi, alfa):
    f, a = math.radians(fi), math.radians(alfa)
    return (math.sin(a) * math.sin(f), -math.sin(a) * math.cos(f), math.cos(a))


def entre(a, b, t):
    w = math.acos(max(-1.0, min(1.0, pto(a, b))))
    if w < 1e-6:
        return a
    return mas(por(a, math.sin((1 - t) * w) / math.sin(w)), b, math.sin(t * w) / math.sin(w))


def relieve(u, hebras=0):
    """Gajos redondos separados por surcos: u entero = surco, u y medio = lomo. Va de -1 a 1."""
    s = abs(math.sin(math.pi * u))
    return 2 * s ** 0.75 - 1 + (0.20 * s * math.cos(2 * math.pi * u * hebras) if hebras else 0.0)


def tramo(D, n):
    """n+1 direcciones parejas a lo largo de una lista de [fi, alfa]; las puntas quedan exactas."""
    P = [direc(*q) for q in D]
    P = [mas(por(P[0], 2), P[1], -1)] + P + [mas(por(P[-1], 2), P[-2], -1)]
    fino = []
    for i in range(1, len(P) - 2):
        for j in range(24):
            t = j / 24
            k = (-t + 2 * t * t - t ** 3, 2 - 5 * t * t + 3 * t ** 3, t + 4 * t * t - 3 * t ** 3, -t * t + t ** 3)
            fino.append(uni(tuple(0.5 * sum(k[e] * P[i - 1 + e][x] for e in range(4)) for x in range(3))))
    fino.append(P[-2])
    s = [0.0]
    for a, b in zip(fino, fino[1:]):
        s.append(s[-1] + math.dist(a, b))
    out, i = [], 0
    for q in range(n + 1):
        x = s[-1] * q / n
        while i < len(s) - 2 and s[i + 1] < x:
            i += 1
        g = (x - s[i]) / ((s[i + 1] - s[i]) or 1.0)
        out.append(uni(mas(por(fino[i], 1 - g), fino[i + 1], g)))
    return out


def orilla(c, por_gajo=2):
    """Contorno del casco como (dirección, u). Medio casco: la raya de en medio y luego la orilla de abajo. Entero: toda la orilla."""
    k = c["casco"]
    if k["entero"]:
        D = k["orilla"][::-1] + [[360 - f, a] for f, a in k["orilla"][1:]]
        return [(d, i / por_gajo) for i, d in enumerate(tramo(D, 2 * k["gajos_orilla"] * por_gajo)[:-1])]
    out, u0 = [], 0
    for D, g in ((k["raya"], k["gajos_raya"]), (k["orilla"], k["gajos_orilla"])):
        T = tramo(D, g * por_gajo)
        for i, d in enumerate(T[:-1]):
            x = d[0] - k["cruza"] * (1 - sm(0, 0.2, d[0]))  # cada mitad se pasa tantito de la raya: así no queda rendija
            out.append((uni((x, d[1], d[2])), u0 + i / por_gajo))
        u0 += g
    return out


def gajos_casco(c):
    k = c["casco"]
    return 2 * k["gajos_orilla"] if k["entero"] else k["gajos_raya"] + k["gajos_orilla"]


def punto_casco(c, o, u, t, sale=None, hebras=0):
    """t: 0 = pie del chonguito, 1 = orilla. Sin 'sale' lleva los gajos peinados."""
    k = c["casco"]
    n, dentro = gajos_casco(c), sale is not None
    baja = 1.0 if k["entero"] else sm(0, 0.7, u - k["gajos_raya"]) * sm(0, 0.7, n - u)  # 0 = en la raya de en medio, 1 = en la orilla de abajo
    largo = 1 + k.get("disparejo", 0) * (math.sin(7.3 * math.floor(u) + 2) + math.sin(3.1 * math.floor(u))) / 2
    t2 = t * (1 + k["pico"] * relieve(u) * t ** 3 * baja * largo)  # abajo los lomos llegan un poco más lejos que los surcos, y no todos igual
    if sale is None:
        sale = k["lomo"] * relieve(u, hebras) * math.sin(math.pi * min(1.0, 0.20 + 0.66 * t))
        sale *= 1 - (1 - baja) * sm(0.78, 0.97, t)  # en la raya los gajos se aplanan y se hunden tantito: se marca y no quedan huecos
        sale -= 0.016 * (1 - baja) * sm(0.85, 1, t) + k["mete"] * baja * sm(0.80, 1, t)  # abajo se mete entre los mechones: no parece gorra
    p = base(c, entre(direc(*k["pie"]), o, t2), sale)
    if k.get("despejado"):  # sin fleco que lo tape, el pelo tiene que librar la cabeza y pegarse en la orilla
        p = afuera(p, -0.02 if dentro else 0.055 - 0.02 * sm(0.85, 1, t))
    return p


def anillos_casco(c):
    """Del pie del chonguito a la orilla, y de regreso por dentro: así queda cerrado y las líneas van hacia el chonguito."""
    k = c["casco"]
    d0, O = direc(*k["pie"]), orilla(c)
    out = [[punto_casco(c, o, u, t) for o, u in O] for t in k["filas"]]
    dentro = [punto_casco(c, o, u, 0.97, -k["grueso"]) for o, u in O]
    return [[base(c, d0, 0.0)]] + out + [dentro] + [[base(c, d0, -k["grueso"])]]


# ------------------------------------------------------------------ chonguito, liga y broches
def lado(d, arriba, si_no=(1.0, 0.0, 0.0)):
    """Dirección de lado para algo que mira hacia d; si mira justo hacia 'arriba', usa si_no."""
    x = cruz(arriba, d)
    return uni(x) if pto(x, x) > 1e-6 else si_no


def ejes(eje):
    Z = uni(tuple(eje))
    X = lado(Z, (0, 1, 0))
    return X, cruz(Z, X), Z


def punto_chongo(q, u, al, hebras=0):
    """u: gajo (entero = surco); al: 0 = punta de arriba, pi = pie."""
    X, Y, Z = ejes(q["eje"])
    f = 2 * math.pi * u / q["gajos"] + q["tuerce"] * (1 - math.cos(al))
    rr = q["radio"] * math.sin(al) ** 0.9 * (1 + q["lomo"] * relieve(u, hebras) * math.sin(al))
    return mas(mas(mas(tuple(q["centro"]), X, rr * math.cos(f)), Y, rr * math.sin(f)), Z, q["radio"] * q["alto"] * math.cos(al))


def anillos_chongo(q):
    J, F = 2 * q["gajos"], q["filas"]
    Z, r = ejes(q["eje"])[2], q["radio"] * q["alto"]
    out = [[punto_chongo(q, j / 2, math.pi * k / F) for j in range(J)] for k in range(1, F)]
    return [[mas(tuple(q["centro"]), Z, r * 0.90)]] + out + [[mas(tuple(q["centro"]), Z, -r)]]


def anillos_liga(q, vueltas=None, lados=None):
    """Dona con ondas: el primer anillo se une también con el último."""
    X, Y, Z = ejes(q["eje"])
    M, L = vueltas or q["vueltas"], lados or q["lados"]
    out = []
    for i in range(M):
        f = 2 * math.pi * i / M
        d = mas(por(X, math.cos(f)), Y, math.sin(f))
        g = q["grueso"] * (1 + 0.22 * math.cos(math.pi * i))
        out.append([mas(mas(tuple(q["centro"]), d, q["radio"] + g * math.cos(a)), Z, g * 0.9 * math.sin(a))
                    for a in (2 * math.pi * l / L + 0.6 for l in range(L))])
    return out


def contorno_estrella(q):
    """10 puntos del contorno, más el centro de adelante y el de atrás."""
    N = uni(tuple(q["mira"]))
    X = lado(N, (0, 0, 1))
    Y = cruz(N, X)
    c = tuple(q["centro"])
    an = []
    for i in range(10):
        a = math.pi / 2 + q["giro"] + i * math.pi / 5
        r = q["radio"] * (1 if i % 2 == 0 else 0.55)
        an.append(mas(mas(c, X, r * math.cos(a)), Y, r * math.sin(a)))
    return an, mas(c, N, q["grueso"]), mas(c, N, -q["grueso"] * 0.6)


# ------------------------------------------------------------------ todo junto
def cargar(ruta):
    with open(ruta, encoding="utf-8") as f:
        return json.load(f)


def piezas(c):
    """Todas las piezas de la malla del juego, ya con las del otro lado. acento: 0 = pelo, 1 y 2 = colores de adorno."""
    P = []

    def pon(nombre, tipo, anillos, doble, **k):
        k = dict(dict(tono=0, acento=0, gajos=0), nombre=nombre, tipo=tipo, **k)
        P.append(dict(k, anillos=anillos, lado="d" if doble else ""))
        if doble:
            P.append(dict(k, lado="i", anillos=[[espejo(p) for p in a][::-1] for a in anillos]))

    k = c["casco"]
    if k.get("visible", True):  # visible=False: solo el adorno, sin pelo
        pon("casco", "casco", anillos_casco(c), not k["entero"], gajos=gajos_casco(c), hoja=(2.7 if k["entero"] else 1.9, 0.86))
    for m in c["mechones"]:
        pon(m["nombre"], "mechon", anillos_mechon(m), m["espejo"], tono=m["tono"], acento=m.get("acento", 0), grupo=m["grupo"])
    for q in c["bolas"]:
        pon(q["nombre"], "bola", anillos_chongo(q), q["espejo"], acento=q.get("acento", 0), gajos=q["gajos"], hoja=(5.55 * q["radio"], 2.73 * q["radio"]))
    for q in c["ligas"]:
        pon(q["nombre"], "liga", anillos_liga(q), q["espejo"], acento=q.get("acento", 1), vuelta=True, hoja=(4.2 * q["radio"], 2.4 * q["grueso"]))
    for q in c["broches"]:
        an, ad, at = contorno_estrella(q)
        pon(q["nombre"], "broche", [[ad], an, [at]], q["espejo"], acento=q.get("acento", 2), hoja=(2.26 * q["radio"],) * 2)
    return P


def triangulos(p):
    A = p["anillos"]
    pares = list(zip(A, A[1:])) + ([(A[-1], A[0])] if p.get("vuelta") else [])
    return sum(max(len(a), len(b)) * (1 if min(len(a), len(b)) == 1 else 2) for a, b in pares)


def fondo_cabeza(p, r=0.58, h=0.59, canto=0.23):
    """Qué tan adentro de la cabeza clásica está un punto (negativo = afuera)."""
    d, z = math.hypot(p[0], p[1]) - (r - canto), abs(p[2]) - (h - canto)
    return canto - (math.hypot(max(d, 0), max(z, 0)) + min(max(d, z), 0))


def afuera(p, margen):
    """Empuja el punto hacia afuera hasta que libre la cabeza por 'margen' studs."""
    for _ in range(60):
        if fondo_cabeza(p) <= -margen:
            break
        p = por(p, 1.005)
    return p


OJOS = (0.16, 0.30)  # la cara de Roblox tiene los ojos en |x| < 0.146 y entre 0.16 y 0.33 de alto, contados desde el centro de la cabeza
LIMITES = {"x": (-1.5, 1.5), "y": (-1.5, 2.0), "z": (-2.41, 2.59)}  # cabello "Classic" de Roblox, medido desde HairAttachment
LIMITES_ADORNO = {"x": (-1.5, 1.5), "y": (-1.5, 1.5), "z": (-1.41, 2.59)}  # un adorno sin pelo va en la categoría Hat, que es más chica


def revisar(c):
    """Cuenta triángulos y mide contra los límites de Roblox y el cuerpo clásico. Devuelve (datos, problemas)."""
    P = piezas(c)
    pts = [(q, p["nombre"] + p["lado"]) for p in P for a in p["anillos"] for q in a]
    r, malo = {"triangulos": sum(triangulos(p) for p in P), "piezas": len(P)}, []
    if r["triangulos"] >= 4000:
        malo.append(f"{r['triangulos']} triángulos: el tope es 4,000. Quita filas o mechones que no se ven")
    for e, (n, (bajo, alto)) in enumerate((LIMITES if c["casco"].get("visible", True) else LIMITES_ADORNO).items()):
        r[n] = [round(min(q[e] for q, _ in pts), 2), round(max(q[e] for q, _ in pts), 2)]
        if r[n][0] < bajo or r[n][1] > alto:
            malo.append(f"se pasa en {n}: {r[n]}, el límite es {[bajo, alto]}")
    dentro = sorted({n for q, n in pts if q[2] < -0.537 and abs(q[1]) < 0.505 and abs(q[0]) < 2.0})
    if dentro:
        malo.append(f"se meten en el cuerpo o los brazos: {dentro}")
    hondo = {}
    for q, n in pts:
        hondo[n] = max(hondo.get(n, 0), fondo_cabeza(q))
    hondo = {n: round(v, 3) for n, v in hondo.items() if v > 0.03}
    if hondo:
        malo.append(f"se meten en la cabeza: {hondo}")
    cara = {}
    for q, n in pts:
        x = abs(q[0])
        falta = OJOS[1] - max(0, x - OJOS[0]) * .77 - q[2]  # en medio no baja de los ojos; hacia los lados puede bajar más
        if x < .42 and q[1] < 0 and q[2] > -.5 and falta > .01:
            cara[n] = max(cara.get(n, 0), round(falta, 2))
    if cara:
        malo.append(f"tapan los ojos (studs que hay que subirlos): {cara}")
    return r, malo
