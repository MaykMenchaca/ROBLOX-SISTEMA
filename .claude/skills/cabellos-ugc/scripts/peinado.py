"""Palabras para describir un peinado en pocas líneas. Cada diseno.py crea un Peinado `p` y le pide mechones.

Ángulos en grados: fi = alrededor de la cabeza (0 = frente, 90 = oreja, 180 = atrás);
al = qué tan abajo (0 = coronilla, 90 = media cabeza; al frente, los ojos de Roblox van de 71 a 83).
Largos en studs, contados desde media cabeza.
Todo lo que lleva espejo se dibuja de un lado y sale en los dos.
"""
import json
import math

import forma as M

RAIZ = -0.047  # las raíces quedan escondidas dentro del grueso del casco (0.07)
AJUSTES = set("nombre grupo tono espejo filas puntos anchos grueso perfil raiz punta filo comba giro giro0 centro eje guia acento".split())
HACIA = {"lados": (False, [96, 37]), "atras": (True, [180, 52]), "arriba": (True, [180, 6]), "suelto": (True, [180, 20])}


class Peinado:
    def __init__(self, nombre, hacia="suelto", pie=None, nuca=None, orejas=False, despejado=False, **casco):
        """hacia: a dónde se peina el pelo de arriba. 'lados' (dos chonguitos o coletas), 'atras', 'arriba' o 'suelto'.
        pie=[fi, al]: otro lugar para la liga; [180, 95] es una coleta o un chongo bajo, y con 'lados' [128, 88] son dos coletas bajas.
        nuca=True: el pelo recogido cubre también la nuca (de fábrica en 'atras' y 'arriba'; con 'lados', si no lleva atras()).
        orejas=True: el pelo recogido baja también por los lados, sin mechones sueltos.
        despejado=True: la frente queda libre y el pelo nace en su orilla; es para peinados sin fleco()."""
        assert hacia in HACIA, f"hacia={hacia!r} no existe; hay: {', '.join(HACIA)}"
        entero, d = HACIA[hacia]
        k = {"entero": entero, "ancho": 0.775, "frente": 0.715, "atras": 0.80, "alto": 0.80, "sube": 0.055, "corre": 0.07,
             "pie": pie or d, "grueso": 0.07, "lomo": 0.034, "cruza": 0.022, "pico": 0.03, "mete": 0.03, "filas": [0.27, 0.52, 0.77, 1.0],
             "raya": [[0, 27], [0, 12], [180, 6], [180, 24], [180, 42], [180, 58], [180, 71]], "gajos_raya": 5,
             "orilla": [[180, 71], [158, 73], [136, 74], [114, 74], [94, 73], [76, 70], [60, 64], [44, 54], [24, 41], [0, 27]], "gajos_orilla": 7}
        if hacia in ("atras", "arriba") if nuca is None else nuca:
            k.update(filas=[.19, .38, .57, .79, 1.0], pico=.05, disparejo=.9, raya=[[0, 27], [0, 12], [180, 6], [180, 24], [180, 42], [180, 62], [180, 82], [180, 102], [180, 122]],
                     orilla=[[180, 122], [160, 122], [140, 112], [120, 107], [104, 99], [90, 86], [76, 74], [60, 64], [44, 54], [24, 41], [0, 27]])
        if orejas:
            k.update(orilla=[[180, 122], [160, 122], [140, 121], [120, 120], [104, 118], [90, 113], [78, 102], [67, 86], [56, 68], [44, 54], [24, 41], [0, 27]], gajos_orilla=8)
        if despejado:
            k.update(raya=[[0, 58], [0, 42], [0, 27], [0, 12], *k["raya"][2:]], orilla=[*k["orilla"][:-4], [60, 70], [44, 65], [24, 60], [0, 58]], gajos_raya=6, grueso=.05, mete=0,
                     filas=[.15, .30, .45, .59, .73, .87, 1.0], despejado=True)
        raros = set(casco) - set(k) - {"visible"}
        assert not raros, f"Peinado no conoce {sorted(raros)}"
        self.propio = pie is not None  # la liga va donde diga el diseño
        self.C = {"nombre": nombre, "casco": dict(k, **casco), "mechones": [], "bolas": [], "ligas": [], "broches": [], "colores": {}}

    # ------------------------------------------------------------ piezas sueltas
    def S(self, fi, al, sale=0.0):
        """Punto sobre la superficie del cabello."""
        return M.base(self.C, M.direc(fi, al), sale)

    def mechon(self, nombre, puntos, anchos, grueso=0.05, filas=8, tono=0, espejo=True, grupo="libre", **k):
        """Una cinta que pasa por los puntos. anchos = mitad del ancho en cada punto. tono: 0 normal, 1 más oscuro (capas de abajo), 2 más claro."""
        assert len(puntos) == len(anchos), f"{nombre}: {len(puntos)} puntos y {len(anchos)} anchos"
        assert nombre not in [m["nombre"] for m in self.C["mechones"]], f"{nombre}: nombre repetido"
        assert not set(k) - AJUSTES, f"{nombre}: no conozco {sorted(set(k) - AJUSTES)}"
        self.C["mechones"].append(dict(dict(perfil="5", raiz=0.85, comba=0.55), nombre=nombre, grupo=grupo, tono=tono, espejo=espejo, filas=filas,
                                       puntos=[[round(v, 3) for v in p] for p in puntos], anchos=[round(a, 3) for a in anchos], grueso=grueso, **k))

    def busca(self, nombre):
        hay = {m["nombre"]: m for m in self.C["mechones"]}
        assert nombre in hay, f"no hay un mechón {nombre!r}; hay: {', '.join(hay)}"
        return hay[nombre]

    def quita(self, *nombres):
        for n in nombres:
            self.busca(n)
        self.C["mechones"] = [m for m in self.C["mechones"] if m["nombre"] not in nombres]

    def cambia(self, nombre, **k):
        """Ajusta un mechón ya puesto: tono, filas, punta, filo, grueso, giro, comba, anchos o puntos."""
        assert not set(k) - AJUSTES, f"{nombre}: no conozco {sorted(set(k) - AJUSTES)}; hay: {', '.join(sorted(AJUSTES))}"
        self.busca(nombre).update(k)

    def cuelga(self, fi, baja, sale, onda, fase, junta, q):
        """Baja derecho desde media cabeza, se va detrás de los hombros y ondea; 'junta' cierra las puntas en grupitos."""
        x, y, z = self.S(fi, 90, sale)
        y += (max(y, 0.62 + sale + 0.20 * (1 - min(1, (x / 0.95) ** 2))) - y) * M.sm(0.0, 0.58, baja)
        g, o = M.sm(0.25, 1.9, baja), onda * M.sm(0.3, 1.2, baja)
        x = x * (1 + 0.10 * g) + o * math.sin(3.4 * baja + fase) + junta * M.sm(0.55, 1, q)
        return (x, y + 0.7 * o * math.sin(3.4 * baja + 1.4 + fase) + 0.04 * g, z - baja)

    def color(self, *nombres, **propios):
        """Qué colores se pintan; el primero es el principal. Los de lista están en pintar.py; uno propio lleva pelo=[4 tonos], acentos=[2]."""
        self.C["colores"] = {**{n: {} for n in nombres}, **propios}

    # ------------------------------------------------------------ atrás
    def atras_uno(self, nombre, fi, largo, w=0.20, tono=1, sale=0.0, grueso=0.055, filas=9, onda=0.055, fase=0.0, junta=0.0, espejo=True, hondo=0.0, **k):
        n = 5
        P = [self.S(fi, 61, RAIZ - hondo), self.S(fi, 71, RAIZ + 0.012 + sale * 0.3 - hondo)]
        P += [self.cuelga(fi, largo * (i / n) ** 1.05 + 0.02, sale, onda, fase, junta, i / n) for i in range(n + 1)]
        self.mechon(nombre, P, [w * v for v in (0.88, 0.96, 1.0, 1.02, 1.04, 1.02, 0.95, 0.82)], grueso, filas, tono, espejo, "atras", **k)

    def atras(self, largo=1.9, onda=0.055, picos=True, filas=9):
        """Capa larga de atrás. picos=False termina casi recto, como recién cortado."""
        for n, fi, l, w, sale, fase, junta, hondo, punta in ((1, 180, 1.04, .20, 0, .4, 0, .032, .58), (2, 158, .94, .205, .012, 0, -.03, 0, .60),
                                                             (3, 137, 1.0, .20, 0, .5, -.05, .010, .58), (4, 117, .82, .185, .008, 1.0, -.07, 0, .56)):
            r = {} if picos else dict(filo=5.0)
            self.atras_uno(f"atras_{n}", fi, largo * (l if picos else 0.97 + 0.01 * n), w, 1, sale, onda=onda, fase=fase, junta=junta if picos else 0,
                           espejo=n > 1, hondo=hondo, filas=filas, punta=punta if picos else 0.80, **r)

    # ------------------------------------------------------------ mechones que bajan desde donde se junta el pelo
    def _nace(self, p):
        """La raíz: debajo de la liga si hay, o dentro del casco."""
        L = [q for q in self.C["ligas"] if q["espejo"] != self.C["casco"]["entero"]]
        if not L:
            return p
        e, o = tuple(L[0]["eje"]), tuple(L[0]["centro"])
        q = M.mas(p, o, -1)
        return M.mas(o, M.uni(M.mas(q, e, -M.pto(q, e))), L[0]["radio"])

    def corona_uno(self, nombre, fi, al, largo, w, tono=0, sale=0.06, filas=9, fase=0.0, junta=0.0, onda=0.05, cae=None, espejo=True, **k):
        d0, d1 = M.direc(*self.C["casco"]["pie"]), M.direc(fi, al)
        P = [M.base(self.C, M.entre(d0, d1, t), g) for t, g in zip((0.27, 0.50, 0.78), (-0.012, 0.034, 0.044))]
        P[0] = self._nace(P[1])
        n = 4 if largo > 1.1 else 3
        P += cae or [self.cuelga(fi, largo * i / n, sale, onda, fase, junta, i / n) for i in range(n + 1)]
        A = [w * v for v in (0.26, 0.52, 0.86)] + [w * v for v in (1.02, 1.03, 1.0, 0.95, 0.80)][-(len(P) - 3):]
        self.mechon(nombre, P, A, 0.042, filas, tono, espejo, "corona", **dict(dict(raiz=0.6, punta=0.45), **k))

    def corona(self, largo=1.36, onda=0.055):
        """Capa de arriba, más corta que la de atrás. 'largo' es el del mechón más largo."""
        self.corona_uno("medio_1", 171, 75, largo, .150, 0, .064, 10, .9, .05, onda * 1.2, punta=.48)
        self.corona_uno("medio_2", 136, 77, largo * .85, .150, 0, .062, 10, 1.5, .03, onda * 1.2, punta=.46)
        self.corona_uno("corona_1", 157, 78, largo * .68, .135, 2, .112, 9, 1.2, .05, onda, punta=.45)
        self.corona_uno("corona_2", 121, 78, largo * .54, .125, 0, .105, 8, 1.7, -.02, onda, punta=.42)
        x, y, z = self.S(92, 90, .080)
        self.corona_uno("corona_3", 93, 76, 0, .105, 2, 0, 8, punta=.40, cae=[(x, y, z), (x, y - .01, -.17), (x * .955, y - .05, -.40)])

    # ------------------------------------------------------------ lados y frente
    def lados(self, hasta=-0.52):
        """Tapan la oreja y terminan arriba del hombro (más abajo de -0.53 se meten en el cuerpo)."""
        for nombre, fi, zt, w, tono, sale, dentro, atras, filas, punta in (
                ("lado_1", 63, .05, .15, 1, .020, .94, 0, 6, .52), ("lado_2", 80, -.005, .165, 0, .036, .94, 0, 6, .54),
                ("lado_3", 99, .005, .175, 1, .020, .94, .05, 6, .54), ("lado_base", 89, .02, .34, 1, -.030, .98, .02, 5, .84)):
            x, y, z = self.S(fi, 90, sale)
            zt += hasta
            P = [self.S(fi, 58, RAIZ), self.S(fi, 69, RAIZ + .012 + sale * .3), (x, y, z), (x * 1.01, y + atras * .5, z + (zt - z) * .55), (x * dentro, y + atras, zt)]
            self.mechon(nombre, P, [w * v for v in (.86, .95, 1.02, 1.02, .85)], .05, filas, tono, True, "lado", comba=.62, punta=punta)

    def frente(self, largo=1.6, sien=True, mejilla=True):
        """Mechón largo por delante del hombro. 'sien' le encima otro que baja de la corona; 'mejilla' pone uno fino junto a la cara."""
        k = largo / 1.6
        P = [self.S(41, 41, RAIZ), self.S(46, 54, -.035), self.S(51, 73, .035), self.S(54, 90, .055)]
        P += [(x, y, z * k) for x, y, z in ((.675, -.545, -.27), (.655, -.625, -.60), (.705, -.67, -.95), (.640, -.705, -1.28), (.700, -.655, -1.60))]
        self.mechon("frente", P, [.115, .135, .148, .15, .148, .142, .135, .12, .10], .055, max(7, round(13 * (0.4 + 0.6 * k))), 0, True, "frente", punta=.56, comba=.45, giro=.35)
        if sien:
            f = M.Mechon(self.C["mechones"][-1])

            def sobre(z, a, alto):  # punto encima del mechón del frente a la altura z
                t = min((i / 400 for i in range(40, 401)), key=lambda t: abs(f._en(t)[0][2] - z * k))
                s = 1 if f.punto(t, 1)[1] > f.punto(t, -1)[1] else -1
                return M.mas(f.punto(t, s * a), f.marco(t)[1], alto)
            self.corona_uno("sien", 60, 66, 0, .125, 2, 0, 11, punta=.55, giro=.2, cae=[self.S(64, 88, .105), sobre(-.24, .85, .05), sobre(-.50, .80, .05), sobre(-.80, .70, .045)])
        if mejilla:
            b = min(1, largo / .8)  # con pelo corto, también es corto
            self.mechon("mejilla", [self.S(27, 33, RAIZ), self.S(32, 50, -.024), self.S(38, 68, .056), (.505, -.612, .08 * b + .20 * (1 - b)), (.530, -.632, -.18 * b + .08 * (1 - b)), (.475, -.658, -.44 * b - .04 * (1 - b))],
                        [.06, .072, .078, .075, .065, .05], .04, 7, 0, True, "frente", raiz=.8, punta=.42, comba=.4, perfil="4")

    # ------------------------------------------------------------ fleco
    def fleco_uno(self, nombre, f0, f1, al, w, tono=0, s=0.02, filas=7, barre=1.7, a0=17, sube=14, s1=None, **k):
        """Sale en el ángulo f0, termina en f1 y baja hasta al. s = cuánto se despega (los que se enciman llevan más)."""
        P = []
        for t in (0, .25, .5, .75, 1):
            a, fi = a0 + (al - a0) * t, f0 + (f1 - f0) * t ** barre
            r = 27 + abs(fi) * .60  # aquí termina el casco
            P.append(self.S(fi, a, RAIZ + ((s if s1 is None or t < .7 else s + (s1 - s) * (t - .5) / .5) - RAIZ) * M.sm(r - 6, r + sube, a)))
        fino = w < .06
        self.mechon(nombre, P, [w * v for v in ((.22, .62, .95, 1.0, .72) if fino else (.62, .92, 1.02, 1.0, .80))], .024 if fino else .044, filas, tono, False, "fleco",
                    **dict(dict(raiz=.5 if fino else .75, comba=.65, perfil="4" if fino else "5", punta=.42, filo=1.5), **k))

    def fleco(self, estilo="cortina"):
        """cortina: abierto a los dos lados. recto: parejo sobre las cejas. ladeado: barrido hacia un lado."""
        self.fleco_uno("fleco_base", 0, 0, 52, .44, 1, -.035, 4, punta=.80, filo=1.8)
        if estilo == "cortina":
            T = (("1", -5, -23, 81, .180, 0, .066, 8, dict(sube=9)), ("2", 5, 13, 72, .145, 1, .080, 7, dict(sube=9, punta=.40)), ("3", 11, 36, 85, .172, 0, .020, 8, dict(punta=.44)),
                 ("4", -14, -43, 89, .145, 1, -.006, 8, dict(punta=.44, filo=1.6)), ("5", 21, 49, 91, .115, 0, -.020, 8, dict(filo=1.6)),
                 ("fino_1", 1, -9, 71, .040, 2, .114, 7, dict(sube=9, s1=.050, barre=2.0, punta=.34)), ("fino_2", 4, 25, 80, .036, 2, .116, 7, dict(sube=9, s1=.045, punta=.34)))
        elif estilo == "recto":
            T = (("1", -2, -4, 71.5, .150, 0, .050, 7, {}), ("2", 9, 13, 69.5, .120, 2, .074, 7, {}), ("3", -13, -19, 72, .150, 2, .072, 7, {}), ("4", 18, 27, 74.5, .165, 0, .042, 7, {}),
                 ("5", -23, -35, 76, .135, 0, .036, 7, {}), ("6", 27, 42, 82, .140, 1, .012, 7, {}), ("7", -30, -47, 85, .135, 1, .006, 7, {}),
                 ("fino_1", 4, 5, 72, .034, 2, .100, 6, {}), ("fino_2", -8, -12, 71.5, .030, 0, .104, 6, {}))
            T = [(*t[:-1], dict(barre=1.1, sube=9, **(dict(punta=.45) if "fino" in t[0] else dict(punta=.80, filo=3.2)))) for t in T]
        elif estilo == "ladeado":
            T = (("1", -10, 6, 71, .165, 0, .080, 8, dict(sube=9)), ("2", -13, -14, 73, .150, 2, .058, 8, dict(sube=9)), ("3", -6, 26, 80, .165, 1, .056, 8, dict(sube=9)),
                 ("4", 2, 43, 88, .150, 0, .030, 8, {}), ("5", -17, -34, 86, .135, 0, .026, 8, {}), ("fino_1", -9, 17, 75, .038, 2, .112, 7, dict(sube=9, s1=.075, punta=.34)))
        else:
            raise ValueError("fleco: cortina, recto o ladeado")
        for n, f0, f1, al, w, tono, s, filas, k in T:
            self.fleco_uno("fleco_" + n, f0, f1, al, w, tono, s, filas, **k)

    # ------------------------------------------------------------ recogidos y adornos
    def _pie(self, alto):
        """Punto y dirección donde se recoge el pelo, separado 'alto' de la cabeza."""
        if self.C["casco"]["entero"] or self.propio:
            e, o = M.uni(M.direc(*self.C["casco"]["pie"])), self.S(*self.C["casco"]["pie"], .012)
        else:
            e, o = M.uni((.60, 0.0, .80)), (.424, .035, .757)
        return M.mas(o, e, alto), e

    def liga(self, radio=.225, grueso=.062, **k):
        o, e = self._pie(0)
        self.C["ligas"].append(dict(dict(nombre="liga", centro=[round(v, 3) for v in o], eje=[round(v, 3) for v in e], radio=radio, grueso=grueso, vueltas=12, lados=3,
                                         espejo=not self.C["casco"]["entero"]), **k))

    def chonguito(self, radio=.315, **k):
        """Uno arriba o atrás, o dos si el pelo va hacia los lados. Ponlo antes que corona(), para que los mechones nazcan de su liga."""
        self.liga(radio * .714)
        o, e = self._pie(radio * .746)
        self.C["bolas"].append(dict(dict(nombre="chonguito", centro=[round(v, 3) for v in o], eje=[round(v, 3) for v in e], radio=radio, alto=.86, gajos=8, filas=6, lomo=.05,
                                         tuerce=1.05, espejo=not self.C["casco"]["entero"]), **k))

    def coleta(self, largo=1.7, grosor=.27, abre=None, onda=.05, cae=.80):
        """Una coleta atrás o arriba, o dos a los lados, según hacia dónde va el pelo. Ponla antes que corona().
        Si llega a los hombros se pasa por atrás a 'cae' studs del centro (negativo = por delante) para no atravesar los brazos."""
        self.liga(grosor * .47, .055)
        o, e = self._pie(0)
        fuera = M.uni((e[0], e[1], 0)) if math.hypot(e[0], e[1]) > .2 else (0, 1, 0)
        lado, doble = M.cruz((0, 0, 1), fuera), not self.C["casco"]["entero"]
        if abre is None:
            abre = .95 if o[2] > .8 and not doble else .13 if o[2] < .2 else .36  # desde la coronilla tiene que librar toda la nuca; una baja cae pegada
        # El centro de la coleta: sale de la liga, hace un arco y cae.
        A = [M.mas(o, e, -.05), M.mas(o, e, .08), M.mas(M.mas(o, e, .20), fuera, abre * .50)]
        for t in (.13, .34, .56, .79, 1.0):
            c = M.mas(M.mas(M.mas(o, fuera, abre * (1 - .22 * t)), (0, 0, 1), -largo * t), lado, onda * math.sin(5 * t))
            h = M.sm(.10, -.42, c[2]) if doble else 0
            A.append((c[0], c[1] + (cae - c[1]) * h, c[2]))
        gira = []
        for i in range(len(A)):
            T = M.uni(M.mas(A[min(i + 1, len(A) - 1)], A[max(i - 1, 0)], -1))
            gira.append(M.uni(M.cruz(T, lado)))
        for n, (a, l, ww, tono) in enumerate(((0, 1.0, 1.1, 0), (72, .94, 1.0, 2), (-72, .97, 1.0, 0), (144, .88, 1.05, 1), (-144, .91, 1.05, 1)), 1):
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            P, G = [], []
            for i, (c, N, r) in enumerate(zip(A, gira, (.20, .26, .44, .54, .56, .50, .36, .16))):
                k = 1 - (1 - l) * max(0, i - 2) / 5
                c = (c[0], c[1], o[2] + (c[2] - o[2]) * k)
                P.append(M.mas(M.mas(c, N, ca * r * grosor), lado, sa * r * grosor))
                G.append([round(v, 3) for v in c])
            self.mechon(f"coleta_{n}", P, [grosor * .66 * ww * v for v in (.34, .42, .80, 1.0, 1.05, 1.0, .82, .55)], .045, 11, tono, doble, "coleta",
                        raiz=1, punta=.58, comba=3.2, guia=G)

    def rizo(self, nombre, desde, largo=1.0, radio=.10, vueltas=2.5, w=.13, tono=0, espejo=True, **k):
        """Mechón en resorte que cuelga desde un punto (x, y, z)."""
        n, (x, y, z) = round(6 * vueltas), desde
        P = []
        for i in range(n + 1):
            a, r = 2 * math.pi * vueltas * i / n, radio * M.sm(0, .18, i / n) * (1 - .35 * i / n)
            P.append((x + r * math.cos(a), y - r * math.sin(a), z - largo * i / n))
        self.mechon(nombre, P, [w] * (n + 1), .022, n, tono, espejo, "rizo", **dict(dict(eje=[x, y], perfil="4", raiz=.6, punta=.75, comba=0), **k))

    def lazo(self, centro, mira, ancho=.62, acento=1, cintas=.55, espejo=False, nombre="lazo"):
        """Moño de listón. mira = hacia dónde da la cara. cintas = largo de las colas (0 = sin colas)."""
        N = M.uni(tuple(mira))
        X = M.lado(N, (0, 0, 1))
        Y, k = M.cruz(N, X), dict(acento=acento, perfil="5", comba=0)
        for s, l in ((1, "a"), (-1, "b")):
            pt = lambda x, y, f: M.mas(M.mas(M.mas(tuple(centro), X, s * x * ancho), Y, y * ancho), N, f * ancho)
            self.mechon(f"{nombre}_{l}", [pt(.02, 0, .03), pt(.16, .03, .10), pt(.34, .05, .10), pt(.52, .05, .02)], [v * ancho for v in (.05, .13, .21, .20)], .07 * ancho / .62, 5, 0, espejo, "adorno",
                        raiz=.8, punta=.80, filo=4, centro=list(M.mas(tuple(centro), N, -4)), **k)
            if cintas:
                self.mechon(f"{nombre}_cinta_{l}", [pt(.03, -.02, .02), pt(.12, -.02 - .4 * cintas, .05), pt(.17, -.02 - .8 * cintas, .03), pt(.24, -.02 - 1.3 * cintas, .03)],
                            [v * ancho for v in (.05, .075, .09, .10)], .025, 5, 1, espejo, "adorno", raiz=.8, punta=.86, filo=5, centro=list(M.mas(tuple(centro), N, -4)), **k)
        self.C["bolas"].append(dict(nombre=f"{nombre}_nudo", centro=[round(v, 3) for v in M.mas(tuple(centro), N, .045 * ancho / .62)], eje=[round(v, 3) for v in Y], radio=round(.105 * ancho, 3), alto=1.1,
                                    gajos=3, filas=4, lomo=0, tuerce=0, acento=acento, espejo=espejo))

    def estrella(self, nombre, sobre, z, radio=.1, giro=.15, a=0.0, acento=2, espejo=False):
        """Broche pegado encima de un mechón, a la altura z. a = de -1 a 1, qué tan a la orilla."""
        f = M.Mechon(self.busca(sobre))
        t = min((i / 400 for i in range(32, 401)), key=lambda t: abs(f._en(t)[0][2] - z))
        N = f.marco(t)[1]
        self.C["broches"].append(dict(nombre=nombre, centro=[round(v, 3) for v in M.mas(f.punto(t, a), N, .012)], mira=[round(v, 3) for v in N], radio=radio, giro=giro,
                                      grueso=round(.44 * radio, 3), acento=acento, espejo=espejo))


def texto(o, n=0):
    """JSON corto: las listas de números van en una línea."""
    s = " " * n
    if isinstance(o, dict):
        return "{\n" + ",\n".join(f"{s} {json.dumps(k, ensure_ascii=False)}: {texto(v, n + 1)}" for k, v in o.items()) + f"\n{s}}}"
    if isinstance(o, list) and o and isinstance(o[0], dict):
        return "[\n" + ",\n".join(s + " " + json.dumps(v, ensure_ascii=False) for v in o) + f"\n{s}]"
    return json.dumps(o, ensure_ascii=False)
