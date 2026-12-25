"""Prepara cabellos para verlos en Roblox Studio puestos en un personaje, sin subir nada.
Deja un módulo y las texturas en la carpeta local de Studio y borra los de la vez pasada (igual que scripts/dev/empaquetar.sh)."""
import glob, json, os, shutil, subprocess, sys, tempfile, time

import pintar

AQUI = os.path.dirname(os.path.abspath(__file__))


def carpeta_de_studio():
    """La del Studio que está abierto; si no hay ninguno, la versión más nueva."""
    r = subprocess.run(["powershell", "-NoProfile", "-Command", "[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false; (Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Select-Object -First 1).Path"],
                       capture_output=True, encoding="utf-8").stdout.strip()  # en UTF-8, por si el usuario de Windows lleva acento
    if not r:
        todos = glob.glob(os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "Versions", "*", "RobloxStudioBeta.exe"))
        if not todos: sys.exit("No encontré Roblox Studio en esta computadora.")
        r = max(todos, key=os.path.getmtime)
    return os.path.join(os.path.dirname(r), "content")


def preparar(carpetas):
    for c in carpetas:
        diseno, modelo, punto = (os.path.join(c, n) for n in ("diseno.py", "modelo.json", "roblox.json"))
        if not all(map(os.path.exists, (diseno, modelo, punto))) or os.path.getmtime(punto) < max(map(os.path.getmtime, (diseno, modelo))):
            sys.exit(f"La forma de {os.path.basename(c)} cambió o no está terminada: corre primero `completo`.")
    destino, marca = carpeta_de_studio(), time.strftime("%Y%m%d%H%M%S")
    for v in glob.glob(os.path.join(destino, "cabellos__*")): os.remove(v)
    with tempfile.TemporaryDirectory() as t:
        src = os.path.join(t, "src"); os.makedirs(src)
        shutil.copy(os.path.join(AQUI, "estudio.luau"), os.path.join(src, "init.luau"))
        json.dump({"name": "Cabellos", "tree": {"$path": "src"}}, open(os.path.join(t, "default.project.json"), "w"))
        for k, c in enumerate(carpetas):
            nombre = os.path.basename(os.path.normpath(c)); d = os.path.join(src, nombre); os.makedirs(d)
            m = json.load(open(os.path.join(c, "modelo.json"), encoding="utf-8"))
            for q in "pnui": json.dump(m[q], open(os.path.join(d, q + ".json"), "w"))
            tex = os.path.join(c, f"tex_{primero(c)}.png")
            final = f"cabellos__{marca}_{k}.png"; shutil.copy(tex, os.path.join(destino, final))
            datos = json.load(open(os.path.join(c, "roblox.json"), encoding="utf-8")); datos["textura"] = "rbxasset://" + final
            json.dump(datos, open(os.path.join(d, "datos.json"), "w"))
        rojo = shutil.which("rojo") or os.path.expanduser("~/.rokit/bin/rojo.exe")
        final = f"cabellos__{marca}.rbxm"
        subprocess.run([rojo, "build", os.path.join(t, "default.project.json"), "-o", os.path.join(destino, final)], check=True, capture_output=True)
    return f'return require(game:GetObjects("rbxasset://{final}")[1])()'


def primero(c):
    """El primer color del diseño, el mismo que lleva cabello.glb."""
    colores = json.load(open(os.path.join(c, "mechones.json"), encoding="utf-8"))["colores"]
    return next(iter(colores or pintar.COLORES))
