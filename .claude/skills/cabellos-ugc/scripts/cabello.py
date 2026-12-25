"""Un solo comando para hacer un cabello.

    python cabello.py nuevo    <carpeta> [inicio]          crea la carpeta con un diseno.py para empezar
    python cabello.py rapido   <carpeta> ["qué cambió"]    revisa la forma (unos 10 s)
    python cabello.py completo <carpeta> ["qué cambió"]    sombras, pintura, todos los colores y archivo para Roblox (unos 30 s)
    python cabello.py color    <carpeta> ["qué cambió"]    solo vuelve a pintar, no cambia la forma
    python cabello.py studio   <carpeta> [<carpeta> …]     lo prepara para verlo puesto en Roblox Studio, sin subirlo

Inicios: suelto, melena, corto, medio_recogido, chonguitos, coletas, coletas_bajas, coleta, coleta_alta, coleta_baja, chongo, chongo_alto,
sin_fleco y accesorio (solo el adorno, sin pelo).
Deja en la carpeta revision.jpg (vistas, líneas y la referencia si hay referencia.png/jpg/webp), colores.jpg y cabello.glb,
y agrega la versión al visor (modelos-3d/cabellos/_visor).
"""
import contextlib, json, os, shutil, subprocess, sys, time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
for salida in (sys.stdout, sys.stderr):
    salida.reconfigure(encoding="utf-8")
from PIL import Image, ImageDraw, ImageFont

import estudio
import forma
import peinado
import pintar

GUARDA = 6  # versiones que se quedan en el visor
INICIOS = {
    "suelto": ('hacia="suelto"', 'p.atras(largo=1.7)\np.corona(largo=1.2)\np.lados()\np.frente(largo=1.3)\np.fleco("cortina")\n'),
    "chonguitos": ('hacia="lados"', 'p.chonguito()\np.atras(largo=1.7)\np.corona(largo=1.2)\np.lados()\np.frente(largo=1.3)\np.fleco("cortina")\n'),
    "coletas": ('hacia="lados", nuca=True', 'p.coleta(largo=1.6)\np.frente(largo=.9)\np.fleco("recto")\n'),
    "coletas_bajas": ('hacia="lados", pie=[128, 88], nuca=True, orejas=True', 'p.coleta(largo=1.3, grosor=.25)\np.frente(largo=.9, sien=False)\np.fleco("cortina")\n'),
    "coleta": ('hacia="atras"', 'p.coleta(largo=1.6)\np.frente(largo=1.0)\np.fleco("ladeado")\n'),
    "coleta_alta": ('hacia="arriba"', 'p.coleta(largo=2.0)\np.frente(largo=1.0)\np.fleco("ladeado")\n'),
    "chongo": ('hacia="atras"', 'p.chonguito(radio=.36)\np.frente(largo=.8)\np.fleco("cortina")\n'),
    "coleta_baja": ('hacia="atras", pie=[180, 95], orejas=True', 'p.coleta(largo=1.2)\np.frente(largo=1.0, sien=False)\np.fleco("ladeado")\n'),
    "medio_recogido": ('hacia="atras"', 'p.chonguito(radio=.30)\np.atras(largo=1.4)\np.corona(largo=1.1)\np.lados()\np.frente(largo=1.1)\np.fleco("cortina")\n'),
    "chongo_alto": ('hacia="arriba", orejas=True', 'p.chonguito(radio=.42, alto=.68, centro=[0, .17, 1.07])\np.frente(largo=.75, sien=False)\np.fleco("recto")\n'),
    "melena": ('hacia="suelto"', 'p.atras(largo=.62, picos=False, onda=.02, filas=6)\np.corona(largo=.58, onda=.02)\np.lados()\np.frente(largo=.75, sien=False)\np.fleco("recto")\n'),
    "corto": ('hacia="suelto"', 'p.atras(largo=.32, onda=.03, filas=6)\np.corona(largo=.34, onda=.04)\np.lados(hasta=-.12)\np.frente(largo=.3, sien=False)\np.fleco("ladeado")\n'),
    "sin_fleco": ('hacia="atras", despejado=True', 'p.chonguito(radio=.36)\np.frente(largo=.9, sien=False)\n'),
    "accesorio": ('visible=False', 'p.lazo((0, -.36, .70), (0, -1, .6), ancho=.9, cintas=.30)\n'),
}


def blender():
    base = r"C:\Program Files\Blender Foundation"
    hay = [os.environ.get("BLENDER", ""), shutil.which("blender") or ""]
    if os.path.isdir(base):
        hay += [os.path.join(base, d, "blender.exe") for d in sorted(os.listdir(base), reverse=True)]
    for r in hay:
        if r and os.path.exists(r):
            return r
    sys.exit("No encontré Blender. Instálalo o pon su ruta en la variable BLENDER.")


def corre(*args):
    return subprocess.Popen([blender(), "-b", *args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")


def espera(*procesos):
    for p in procesos:
        sale = p.communicate()[0]
        if p.returncode:
            sys.exit("Blender falló:\n" + "\n".join(sale.splitlines()[-25:]))


def forma_de(texto):
    """Lo que hay en mechones.json sin contar los colores."""
    return {k: v for k, v in json.loads(texto).items() if k != "colores"}


def colores_de(c):
    """Los colores del diseño, completos; se detiene si alguno no existe o le faltan tonos."""
    todos = {k: dict(pintar.COLORES.get(k, {}), **v) for k, v in (c["colores"] or pintar.COLORES).items()}
    raros = [k for k, v in todos.items() if len(v.get("pelo", [])) != 4 or len(v.get("acentos", [])) != 2]
    if raros:
        sys.exit(f"No conozco estos colores: {raros}. Hay {list(pintar.COLORES)}; uno propio lleva pelo=[4 tonos] y acentos=[2 tonos].")
    return todos


def disena(carpeta, solo_color=False):
    """Corre diseno.py, revisa medidas y escribe mechones.json."""
    ruta = os.path.join(carpeta, "diseno.py")
    if not os.path.exists(ruta):
        sys.exit(f"No existe {ruta}. Créalo con `nuevo`.")
    g = {"Peinado": peinado.Peinado, "M": forma}
    exec(compile(open(ruta, encoding="utf-8").read(), ruta, "exec"), g)
    c = g["p"].C
    datos, malo = forma.revisar(c)
    print("FORMA", json.dumps(datos, ensure_ascii=False))
    cuenta = {}
    for p in forma.piezas(c):
        cuenta[p["nombre"]] = cuenta.get(p["nombre"], 0) + forma.triangulos(p)
    print("MÁS PESADOS", dict(sorted(cuenta.items(), key=lambda q: -q[1])[:6]))
    if malo:
        sys.exit("ARREGLA ESTO ANTES DE SEGUIR:\n - " + "\n - ".join(malo))
    colores_de(c)  # antes de escribir nada: una vuelta que falla no debe dejar anotada una forma que no se armó
    guardado, nuevo = os.path.join(carpeta, "mechones.json"), peinado.texto(c) + "\n"
    if solo_color:
        if not all(os.path.exists(os.path.join(carpeta, n)) for n in ("mechones.json", "hoja.json", "horno.npz")):
            sys.exit("Todavía no hay sombras que pintar: corre primero `completo`.")
        if forma_de(open(guardado, encoding="utf-8").read()) != forma_de(nuevo):
            sys.exit("También cambió la forma, y `color` solo pinta: corre `completo`.")
    else:  # lo que salió de la forma anterior ya no vale; `completo` lo vuelve a hacer
        for n in ("horno.npz", "roblox.json", "cabello.glb"):
            with contextlib.suppress(FileNotFoundError):
                os.remove(os.path.join(carpeta, n))
    open(guardado, "w", encoding="utf-8").write(nuevo)
    return c


def limpia_colores(carpeta, colores):
    """Quita las texturas y fotos de los colores que ya no están en el diseño."""
    for n in os.listdir(carpeta):
        if n.startswith("tex_") and n.endswith(".png") and n[4:-4] not in colores:
            os.remove(os.path.join(carpeta, n))
            for vista in ("frente", "diagonal", "lado", "atras", "arriba"):
                with contextlib.suppress(FileNotFoundError):
                    os.remove(os.path.join(carpeta, "fotos", f"{n[4:-4]}_{vista}.png"))


def hoja(carpeta, destino, fotos, columnas, alto=620):
    """Junta fotos con su nombre. La referencia, si existe, va primero."""
    ref = [os.path.join(carpeta, "referencia." + e) for e in ("png", "jpg", "jpeg", "webp")]
    ims = []
    for r in [r for r in ref if os.path.exists(r) and "revision" in destino][:1]:
        im = Image.open(r).convert("RGBA")
        lisa = Image.new("RGBA", im.size, (186, 187, 194, 255))  # si trae fondo transparente, que no salga negro
        ims.append(("referencia", Image.alpha_composite(lisa, im).convert("RGB")))
    ims += [(os.path.basename(f)[:-4].replace("_", " "), Image.open(f).convert("RGB")) for f in fotos]
    w = max(round(i.width * alto / i.height) for n, i in ims if n != "referencia")
    doble = int(ims[0][0] == "referencia")  # la referencia ocupa dos lugares, para que se pueda comparar
    filas = -(-(len(ims) + doble) // columnas)
    H = Image.new("RGB", (w * columnas, alto * filas), (186, 187, 194))
    d = ImageDraw.Draw(H)
    letra = ImageFont.load_default(22)
    for k, (n, i) in enumerate(ims):
        lugar = k + doble if k else 0
        ancho = w * 2 if n == "referencia" else w
        e = min(ancho / i.width, alto / i.height)
        i = i.resize((round(i.width * e), round(i.height * e)))
        x, y = lugar % columnas * w, lugar // columnas * alto
        H.paste(i, (x + (ancho - i.width) // 2, y + (alto - i.height) // 2))
        d.text((x + 12, y + 8), n, fill=(30, 32, 44), font=letra)
    H.save(os.path.join(carpeta, destino), quality=90)


@contextlib.contextmanager
def turno(raiz):
    """Uno a la vez: si dos cabellos terminan juntos, el segundo espera a que el primero anote su versión."""
    seguro = os.path.join(raiz, ".turno")
    for _ in range(150):
        try:
            os.mkdir(seguro)
            break
        except OSError:  # la tiene el otro, o Windows todavía la está borrando
            with contextlib.suppress(OSError):
                if time.time() - os.path.getmtime(seguro) > 10:  # quedó de una vuelta que se cortó
                    os.rmdir(seguro)
            time.sleep(0.1)
    try:
        yield
    finally:
        with contextlib.suppress(OSError):
            os.rmdir(seguro)


def al_visor(carpeta, c, colores, nota):
    raiz = os.path.join(os.path.dirname(carpeta), "_visor")
    os.makedirs(raiz, exist_ok=True)
    with turno(raiz):
        return anota(raiz, carpeta, c, colores, nota)


def anota(raiz, carpeta, c, colores, nota):
    ident = os.path.basename(carpeta)
    shutil.copy(os.path.join(AQUI, "..", "visor", "index.html"), raiz)
    shutil.copy(os.path.join(carpeta, "maniqui.json"), raiz)
    ruta = os.path.join(raiz, "lista.json")
    L = json.load(open(ruta, encoding="utf-8")) if os.path.exists(ruta) else {"ultimo": "", "peinados": []}
    q = next((k for k in L["peinados"] if k["id"] == ident), None)
    if not q:
        q = {"id": ident, "versiones": []}
        L["peinados"].append(q)
    n = q["versiones"][-1]["v"] + 1 if q["versiones"] else 1
    v = os.path.join(raiz, ident, f"v{n}")
    os.makedirs(v, exist_ok=True)  # puede existir si una vuelta se cortó a la mitad
    shutil.copy(os.path.join(carpeta, "modelo.json"), v)
    for k in colores:
        Image.open(os.path.join(carpeta, f"tex_{k}.png")).save(os.path.join(v, k + ".webp"), quality=86)
    r = json.load(open(os.path.join(carpeta, "hoja.json")))["revision"]
    q["nombre"] = c["nombre"]
    q["versiones"].append(dict(v=n, nota=nota, hora=time.strftime("%H:%M"), triangulos=r["triangulos"], medidas=r["medidas"], abiertas=r["orillas_abiertas"],
                               colores=[dict(id=k, muestra=x["pelo"][:3]) for k, x in colores.items()]))
    for vieja in q["versiones"][:-GUARDA]:
        shutil.rmtree(os.path.join(raiz, ident, f"v{vieja['v']}"), ignore_errors=True)
    q["versiones"] = q["versiones"][-GUARDA:]
    L["ultimo"] = ident
    json.dump(L, open(ruta + ".tmp", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for intento in range(20):  # de un jalón, para que el visor nunca lea un archivo a medias
        try:
            os.replace(ruta + ".tmp", ruta)
            break
        except PermissionError:  # el visor lo está leyendo justo ahora
            time.sleep(0.05)
    else:
        sys.exit("No pude actualizar " + ruta)
    return n


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ("nuevo", "rapido", "completo", "color", "studio"):
        sys.exit(__doc__)
    modo, carpeta, extra = sys.argv[1], os.path.abspath(sys.argv[2]), " ".join(sys.argv[3:])
    if modo == "studio":
        print("Corre esto en Studio, en modo Edit:\n" + estudio.preparar([os.path.abspath(x) for x in sys.argv[2:]]))
        return
    if modo == "nuevo":
        if (extra or "suelto") not in INICIOS:
            sys.exit("Inicios que hay: " + ", ".join(INICIOS))
        hacia, cuerpo = INICIOS[extra or "suelto"]
        ruta = os.path.join(carpeta, "diseno.py")
        if os.path.exists(ruta):
            sys.exit("Ya existe " + ruta)
        os.makedirs(carpeta, exist_ok=True)
        nombre = os.path.basename(carpeta).replace("-", " ").capitalize()
        open(ruta, "w", encoding="utf-8").write(f'p = Peinado("{nombre}", {hacia})\n{cuerpo}')
        print("Listo:", ruta)
        return
    t0 = t = time.time()
    tiempos = {}

    def marca(k):
        nonlocal t
        tiempos[k], t = round(time.time() - t, 1), time.time()
    c = disena(carpeta, modo == "color")
    todos = colores_de(c)
    limpia_colores(carpeta, todos)
    colores = dict(list(todos.items())[:1]) if modo == "rapido" else todos
    if modo != "color":
        espera(corre("--factory-startup", "--python-exit-code", "1", "--python", os.path.join(AQUI, "malla.py"), "--", carpeta, *(["rapido"] if modo == "rapido" else [])))
        marca("malla")
    r = json.load(open(os.path.join(carpeta, "hoja.json")))["revision"]
    print("MALLA", json.dumps(r, ensure_ascii=False))
    for k, bien in (("orillas_abiertas", 0), ("mas_de_4_lados", 0), ("caras_sin_area", 0), ("uv_fuera", 0)):
        if r[k] != bien:
            print(f"AVISO: {k} = {r[k]}")
    pintar.pintar(carpeta, colores)
    marca("pintura")
    v = al_visor(carpeta, c, colores, extra or {"rapido": "Revisión de la forma", "completo": "Con sombras y todos los colores", "color": "Colores nuevos"}[modo])
    principal, *otros = colores
    abre = lambda guion, *k: corre(os.path.join(carpeta, "cabello.blend"), "--python-exit-code", "1", "--python", os.path.join(AQUI, guion), "--", carpeta, *k)
    hace = [abre("fotos.py", principal + ":frente,diagonal,lado,atras,arriba,malla", *[k + ":diagonal" for k in otros])]
    if modo != "rapido":
        hace.append(abre("exporta.py", principal))
    espera(*hace)
    d = os.path.join(carpeta, "fotos")
    hoja(carpeta, "revision.jpg", [os.path.join(d, f"{principal}_{x}.png") for x in ("frente", "diagonal", "lado", "atras", "arriba")] + [os.path.join(d, "lineas_malla.png")], 4 if any(os.path.exists(os.path.join(carpeta, "referencia." + e)) for e in ("png", "jpg", "jpeg", "webp")) else 3)
    if otros:
        hoja(carpeta, "colores.jpg", [os.path.join(d, f"{k}_diagonal.png") for k in colores], min(5, len(colores)))
    marca("fotos")
    print(f"LISTO versión {v} del visor. Segundos: {json.dumps(tiempos, ensure_ascii=False)}, total {time.time() - t0:.0f}")


if __name__ == "__main__":
    main()
