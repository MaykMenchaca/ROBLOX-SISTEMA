"""Arma en Blender la malla del juego con las curvas de mechones.json y hornea las sombras para pintarla.

Uso: blender -b --factory-startup --python malla.py -- carpeta_del_diseño [rapido]
Lee mechones.json y deja cabello.blend, modelo.json (para el visor), hoja.json (dónde va cada mechón en la textura)
y horno.npz (sombras, altura y hacia dónde mira cada punto). Con 'rapido' no hornea: sirve para revisar la forma.
Medidas en studs, centro de la cabeza en el origen, frente = -Y, arriba = +Z.
"""
import json, math, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
import bpy, bmesh
import numpy as np
import forma as M

ARG = sys.argv[sys.argv.index("--") + 1:]
OUT, RAPIDO = os.path.abspath(ARG[0]), "rapido" in ARG
for o in list(bpy.data.objects):  # el archivo de inicio trae un cubo, una luz y una cámara: tapan la cabeza y ensucian las sombras
    bpy.data.objects.remove(o)
PX, MARGEN, VISTA = 1024, 7, 0.78  # VISTA: parte del ancho de cada tira que se ve por fuera; el resto es la cara de atrás
c = M.cargar(os.path.join(OUT, "mechones.json"))
datos = {m["nombre"]: m for m in c["mechones"]}
P = M.piezas(c)

# ------------------------------------------------------------- hoja: una tira derecha por mechón, para que las hebras pintadas lo sigan
PESO = {"fleco_base": 0.45, "lado_base": 0.5, "atras": 0.82, "fleco": 1.15}
tiras, vistos = [], set()
for p in P:
    n = p["nombre"]
    p["repetida"] = n in vistos  # la del otro lado usa la misma tira
    if n in vistos:
        continue
    vistos.add(n)
    if n in datos:
        k = PESO.get(n, PESO.get(p["grupo"], 1.0))
        tiras.append((n, 2 * max(datos[n]["anchos"]) * 1.12 / VISTA * k, M.Mechon(datos[n]).largo * k))
    else:
        tiras.append((n, *p["hoja"]))


def empacar(T, lado):
    """Acomoda los rectángulos de mayor a menor en el hueco más bajo. Regresa None si no caben."""
    cielo, pos = [(0, 0, lado)], {}
    for n, w, h in sorted(T, key=lambda q: (-q[2], -q[1])):
        mejor = None
        for i, (x, _, _) in enumerate(cielo):
            if x + w > lado:
                continue
            y, falta, j = 0, w, i
            while falta > 0:
                y, falta, j = max(y, cielo[j][1]), falta - cielo[j][2], j + 1
            if y + h <= lado and (mejor is None or (y, x) < mejor):
                mejor = (y, x)
        if mejor is None:
            return None
        y, x = mejor
        pos[n] = (x, y, w, h)
        nuevo = [(x, y + h, w)]
        for a, b, d in cielo:
            if a + d <= x or a >= x + w:
                nuevo.append((a, b, d))
                continue
            if a < x:
                nuevo.append((a, b, x - a))
            if a + d > x + w:
                nuevo.append((x + w, b, a + d - x - w))
        cielo = sorted(nuevo)
    return pos


lo, hi, hoja = 60.0, 700.0, None
for _ in range(18):
    s = (lo + hi) / 2
    r = empacar([(n, int(w * s) + 2 * MARGEN, int(h * s) + 2 * MARGEN) for n, w, h in tiras], PX)
    lo, hi, hoja = (s, hi, r) if r else (lo, s, hoja)
RECT = {n: (x + MARGEN, y + MARGEN, w - 2 * MARGEN, h - 2 * MARGEN) for n, (x, y, w, h) in hoja.items()}

# ------------------------------------------------------------- malla
bm = bmesh.new()
UV, UVB = bm.loops.layers.uv.new("UVMap"), bm.loops.layers.uv.new("horno")
tono = bm.faces.layers.int.new("pieza")


def equis(p, j, n, atras):
    """Posición a lo ancho de la tira para el punto j del anillo."""
    if p["nombre"] in datos:
        perfil = M.PERFILES[datos[p["nombre"]].get("perfil", "6")]
        if not atras:
            return VISTA * (perfil[j][0] + 1) / 2
        ex = sum(f for _, f in perfil)
        return VISTA + 0.02 + (0.98 - VISTA) * (j - ex + 1) / (n - ex + 1)
    return j / n


def ye(p, k, na):
    """Posición a lo largo de la tira para el anillo k."""
    if p["nombre"] == "casco":
        f = [0.0] + [0.84 * t for t in c["casco"]["filas"]] + [0.91, 1.0]
        return f[k]
    return k / (na - 1)


for ip, p in enumerate(P):
    A = [a[::-1] for a in p["anillos"]] if p["lado"] == "i" else p["anillos"]
    V = [[bm.verts.new(q) for q in a] for a in A]
    x0, y0, w, h = RECT[p["nombre"]]
    pares = [(k, k + 1) for k in range(len(A) - 1)] + ([(len(A) - 1, 0)] if p.get("vuelta") else [])
    caras = []
    for ka, kb in pares:
        a, b = V[ka], V[kb]
        n = max(len(a), len(b))
        for j in range(n):
            j2 = (j + 1) % n
            if p["tipo"] == "broche":
                m = (x0 + w / 2, y0 + h / 2)
                q = lambda i: (m[0] + w / 2 * (1 if i % 2 == 0 else 0.55) * math.cos(math.pi / 2 + i * math.pi / 5),
                               m[1] - h / 2 * (1 if i % 2 == 0 else 0.55) * math.sin(math.pi / 2 + i * math.pi / 5))
                vs, us = ([a[0], b[j], b[j2]], [m, q(j), q(j2)]) if len(a) == 1 else ([b[0], a[j], a[j2]], [m, q(j), q(j2)])
            elif p["tipo"] == "liga":
                u = lambda i, l: (x0 + w * i / len(A), y0 + h * l / n)
                kb2 = kb or len(A)
                vs, us = [a[j], a[j2], b[j2], b[j]], [u(ka, j), u(ka, j + 1), u(kb2, j + 1), u(kb2, j)]
            else:
                ex = 0
                if p["nombre"] in datos:
                    ex = sum(f for _, f in M.PERFILES[datos[p["nombre"]].get("perfil", "6")])
                atras = ex and j >= ex - 1
                xa, xb = equis(p, j, n, atras), equis(p, j + 1 if not ex or atras else j2, n, atras)
                ya, yb = ye(p, ka, len(A)), ye(p, kb, len(A))
                u = lambda x, y: (x0 + w * x, y0 + h * y)
                if len(a) == 1:
                    vs, us = [a[0], b[j], b[j2]], [u((xa + xb) / 2, ya), u(xa, yb), u(xb, yb)]
                elif len(b) == 1:
                    vs, us = [b[0], a[j2], a[j]], [u((xa + xb) / 2, yb), u(xb, ya), u(xa, ya)]
                else:
                    vs, us = [a[j], a[j2], b[j2], b[j]], [u(xa, ya), u(xb, ya), u(xb, yb), u(xa, yb)]
            f = bm.faces.new(vs)
            f.smooth, f[tono] = p["tipo"] != "broche", ip
            for l, (x, y) in zip(f.loops, us):
                l[UV].uv = (x / PX, 1 - y / PX)
                l[UVB].uv = (x / PX + (2 if p["repetida"] else 0), 1 - y / PX)
            caras.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=caras)
    vol = sum(f.calc_center_median().dot(f.normal) * f.calc_area() for f in caras)
    if vol < 0:
        bmesh.ops.reverse_faces(bm, faces=caras)

me = bpy.data.meshes.new("Cabello")
bm.normal_update()
bm.to_mesh(me)
ob = bpy.data.objects.new("Cabello", me)
bpy.context.scene.collection.objects.link(ob)
co = np.array([v.co for v in me.vertices])
rep = dict(
    triangulos=sum(len(f.vertices) - 2 for f in me.polygons), caras=len(me.polygons), vertices=len(me.vertices),
    cuadros_pct=round(100 * sum(len(f.vertices) == 4 for f in me.polygons) / len(me.polygons), 1),
    mas_de_4_lados=sum(len(f.vertices) > 4 for f in me.polygons), orillas_abiertas=sum(not e.is_manifold for e in bm.edges),
    caras_sin_area=sum(f.area < 1e-6 for f in me.polygons), pixeles_por_stud=round(lo),
    medidas=[round(float(x), 3) for x in co.max(0) - co.min(0)],
    uv_fuera=int(sum(not 0 <= x <= 1 for l in me.uv_layers["UVMap"].uv for x in l.vector)))
print("REVISION", json.dumps(rep))
piezas = {}
for p in P:
    if not p["repetida"]:
        piezas[p["nombre"]] = dict(rect=RECT[p["nombre"]], tipo=p["tipo"], tono=p["tono"], acento=p["acento"], gajos=p["gajos"])
json.dump(dict(px=PX, vista=VISTA, margen=MARGEN, piezas=piezas, revision=rep), open(os.path.join(OUT, "hoja.json"), "w"), indent=1)

# ------------------------------------------------------------- maniquí clásico (para las fotos y para que haga sombra)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.58, depth=1.18)
cuerpo = [bpy.context.object]
mo = cuerpo[0].modifiers.new("b", "BEVEL"); mo.width, mo.segments, mo.limit_method = 0.2, 6, "ANGLE"
for x, z, sx, sz in ((0, -1.39, 1.94, 1.70), (-1.5, -1.6, 0.99, 2.0), (1.5, -1.6, 0.99, 2.0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, 0, z))
    o = bpy.context.object; o.scale = (sx, 1.0, sz); cuerpo.append(o)
    mo = o.modifiers.new("b", "BEVEL"); mo.width, mo.segments = 0.05, 3
# Ojos y boca donde los tiene la cara de Roblox (medido en Studio): de ahí sale hasta dónde puede bajar el fleco.
for x, z, sx, sz in ((-0.109, 0.244, 0.038, 0.084), (0.109, 0.244, 0.038, 0.084), (0, -0.316, 0.171, 0.026)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(x, -0.578, z))
    o = bpy.context.object; o.scale = (sx, 0.02, sz); o.name = "ojo"; cuerpo.append(o)
for i, o in enumerate(cuerpo):
    o["maniqui"] = 1
    for f in o.data.polygons:
        f.use_smooth = True

# ------------------------------------------------------------- hornear
NPZ = os.path.join(OUT, "horno.npz")
if os.path.exists(NPZ):
    os.remove(NPZ)
if not RAPIDO:
    S = bpy.context.scene
    S.render.engine = "CYCLES"
    S.cycles.device, S.cycles.use_denoising = "CPU", False
    S.world = S.world or bpy.data.worlds.new("w")
    S.world.light_settings.distance = 0.40
    ma = bpy.data.materials.new("horno"); ma.use_nodes = True
    me.materials.append(ma)
    nodo = ma.node_tree.nodes.new("ShaderNodeTexImage"); ma.node_tree.nodes.active = nodo
    me.uv_layers.active = me.uv_layers["horno"]
    me.uv_layers["horno"].active_render = True
    for o in bpy.data.objects:
        o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    sale = {}
    for tipo, extra in (("AO", {}), ("POSITION", {}), ("NORMAL", dict(normal_space="OBJECT"))):
        im = bpy.data.images.new(tipo, PX, PX, float_buffer=True, alpha=True)
        im.colorspace_settings.name = "Non-Color"
        nodo.image = im
        S.cycles.samples = 24 if tipo == "AO" else 1
        bpy.ops.object.bake(type=tipo, margin=MARGEN, use_clear=True, **extra)
        a = np.empty(PX * PX * 4, np.float32); im.pixels.foreach_get(a)
        sale[tipo] = a.reshape(PX, PX, 4)[::-1].astype(np.float32)
    # Solo lo que usa pintar.py, y comprimido: completo pesaba 33 MB por cabello.
    np.savez_compressed(NPZ, **{k: v.astype(np.float16) for k, v in dict(ao=sale["AO"][..., 0], alto=sale["POSITION"][..., 2], nz=sale["NORMAL"][..., 2] * 2 - 1).items()})
    me.materials.clear()
me.uv_layers.active = me.uv_layers["UVMap"]
me.uv_layers["UVMap"].active_render = True
me.uv_layers.remove(me.uv_layers["horno"])


# ------------------------------------------------------------- modelo para la página: caras en triángulos y líneas solo de los cuadros
def para_pagina(m, uv=None):
    n, R = [q.vector for q in m.corner_normals], dict(p=[], n=[], u=[], i=[], l=[])
    ya, orillas = {}, set()
    for f in m.polygons:
        ids = []
        for l in f.loop_indices:
            v = m.loops[l].vertex_index
            k = (v, *(round(x, 5) for x in (uv[l].vector if uv else ())), *(round(x, 2) for x in n[l]))
            if k not in ya:
                ya[k] = len(ya)
                R["p"] += [round(x, 4) for x in m.vertices[v].co]
                R["n"] += [round(x, 3) for x in n[l]]
                R["u"] += [round(x, 5) for x in uv[l].vector] if uv else []
            ids.append(ya[k])
        for q in range(1, len(ids) - 1):
            R["i"] += [ids[0], ids[q], ids[q + 1]]
        for q, w in zip(f.vertices, range(len(ids))):
            o = tuple(sorted((q, f.vertices[(w + 1) % len(ids)])))
            if o not in orillas:
                orillas.add(o)
                R["l"] += [ids[w], ids[(w + 1) % len(ids)]]
    return R


json.dump(para_pagina(me, me.uv_layers["UVMap"].uv), open(os.path.join(OUT, "modelo.json"), "w"), separators=(",", ":"))
dg, partes = bpy.context.evaluated_depsgraph_get(), []
for o in cuerpo:
    m = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    m.transform(o.matrix_world)
    q = para_pagina(m)
    del q["u"], q["l"]
    partes.append(dict(q, c=[0.07, 0.06, 0.10, 1] if o.name.startswith("ojo") else [0.86, 0.86, 0.89, 1]))
json.dump(partes, open(os.path.join(OUT, "maniqui.json"), "w"), separators=(",", ":"))
bpy.context.preferences.filepaths.save_version = 0  # sin copias .blend1
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "cabello.blend"))
