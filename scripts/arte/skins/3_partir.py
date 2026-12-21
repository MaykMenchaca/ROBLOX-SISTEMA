# Paso 3: parte el personaje en piezas R15 a la medida del cuerpo clásico de bloques (studs, pies en z=0).
# Uso: blender -b --factory-startup --python 3_partir.py -- carpeta_salida
# Cada articulación lleva dos puntas redondas (una por pieza) con la textura de la pieza vecina:
# al doblarse giran una dentro de otra y no se ve hueco. Los cortes verticales llevan tapa.
import bpy, bmesh, sys, math, mathutils
import numpy as np
OUT = sys.argv[sys.argv.index("--")+1]

# ===== AJUSTAR EN CADA PERSONAJE =====
# Medidas en píxeles sobre la vista de frente (x desde la izquierda, y desde arriba).
S, GROUND, CXF = 144.5, 987.0, 511.5     # píxeles por stud, piso y centro
PX_IZQ, PX_DER, PX_ARRIBA = 230, 793, 37 # orillas de los brazos y punta del pelo
PX_TORSO = 367                           # orilla izquierda del torso (donde empieza el brazo)
PX_CABEZA = (410, 613)                   # orillas de la cara
PX_PELO, PX_MANO = 232, 676              # donde empieza el pelo y donde acaba la mano
# Colores de la ropa (RGB) para tapar los cortes, y a qué altura (studs) va cada franja.
COLORES = {"torso": (236, 137, 85), "manga": (0, 72, 122), "piel": (178, 184, 150), "bota": (0, 40, 80), "cinta": (5, 62, 165)}
FRANJAS_TORSO = ((None, 2.34, "torso"), (2.34, 2.71, "cinta"), (2.71, None, "torso"))
FRANJAS_BRAZO = ((None, 2.34, "piel"), (2.34, 2.68, "cinta"), (2.68, 3.5, "piel"), (3.5, None, "manga"))
FRANJAS_PIERNA = ((None, 0.55, "bota"), (0.55, None, "torso"))
MAX_TRIS = 10742                         # tope de Roblox para un cuerpo completo del catálogo
# =====================================

K = 4.0 / 4.2
X = lambda px: (px - CXF) / S * K
Z = lambda py: (GROUND - py) / S * K
bpy.ops.wm.open_mainfile(filepath=f"{OUT}/limpio.blend")
src = bpy.data.objects["Personaje"]; me = src.data
co = [v.co.copy() for v in me.vertices]
xmin = min(c.x for c in co); xmax = max(c.x for c in co); zmax = max(c.z for c in co)
s = ((X(PX_DER) - X(PX_IZQ)) / (xmax - xmin) + Z(PX_ARRIBA) / zmax) / 2
for v in me.vertices:
    v.co.x = X(PX_IZQ) + (v.co.x - xmin) * s; v.co.y *= s; v.co.z *= s
zlo = min(v.co.z for v in me.vertices)
XA, XC = X(PX_TORSO), 0.0
ty = [v.co.y for v in me.vertices if XA < v.co.x < -XA and 2.4 < v.co.z < 3.9]
yc = (min(ty) + max(ty)) / 2
for v in me.vertices:
    v.co.y -= yc; v.co.z -= zlo
me.update()
INF = 99.0
# alturas de giro del cuerpo de bloques, medidas en Studio
KNEE, ANKLE, HIP, WAIST, NECK, ELBOW, WRIST = 1.178, 0.30, 2.0, 2.4, 4.0, 3.035, 2.275
ZH1 = Z(PX_PELO); HX0, HX1 = X(PX_CABEZA[0]), X(PX_CABEZA[1])
HB = Z(PX_MANO) - 0.08                 # fondo de la mano
mat = me.materials[0]
img = [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"][0].image
TW, TH = img.size
px = np.empty(TW * TH * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(TH, TW, 4)
def texel(uv):
    return px[min(max(int(uv[1] * TH), 0), TH - 1), min(max(int(uv[0] * TW), 0), TW - 1), :3]
uvl = me.uv_layers.active.data
ys = []
for p in me.polygons:
    c = p.center
    if HX0 < c.x < HX1 and NECK + 0.2 < c.z < ZH1 - 0.1:
        u = np.mean([uvl[li].uv[:] for li in p.loop_indices], 0); r, g, b = texel(u)
        if (r + g + b) / 3 > 0.3 and g > b: ys.append(c.y)
ys.sort(); HY0, HY1 = ys[int(len(ys) * 0.01)] - 0.05, ys[int(len(ys) * 0.99)] + 0.05
B = lambda x0, x1, z0, z1, y0=-INF, y1=INF: (x0, x1, y0, y1, z0, z1)

def clip(box, slices=()):
    x0, x1, y0, y1, z0, z1 = box
    bm = bmesh.new(); bm.from_mesh(me)
    for co_, no in (((x0,0,0),(-1,0,0)),((x1,0,0),(1,0,0)),((0,y0,0),(0,-1,0)),((0,y1,0),(0,1,0)),((0,0,z0),(0,0,-1)),((0,0,z1),(0,0,1))):
        if max(abs(v) for v in co_) >= INF: continue
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=co_, plane_no=no, clear_outer=True)
    for z in slices:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(0,0,z), plane_no=(0,0,1))
    return bm

def hull2d(pts):
    pts = sorted(set(pts))
    if len(pts) < 3: return []
    cr = lambda o,a,b: (a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    def half(ps):
        h = []
        for p in ps:
            while len(h) >= 2 and cr(h[-2], h[-1], p) <= 1e-9: h.pop()
            h.append(p)
        return h[:-1]
    return half(pts) + half(pts[::-1])

# Colores de las tapas: el punto de la textura más parecido y más liso.
def find_uv(rgb):
    best, bu = 9e9, None
    for p in me.polygons:
        if p.area < 1e-4: continue
        u = np.mean([uvl[li].uv[:] for li in p.loop_indices], 0)
        i, j = int(u[1] * TH), int(u[0] * TW)
        win = px[max(i-3,0):i+4, max(j-3,0):j+4, :3].reshape(-1, 3)
        if len(win) < 40: continue
        e = ((win - rgb) ** 2).sum(1).mean()
        if e < best: best, bu = e, u
    print("COLOR", rgb, "error", round(float(best), 4), texel(bu)); return bu
UVS = {nombre: find_uv(np.array(c) / 255) for nombre, c in COLORES.items()}
franjas = lambda fs: tuple((-INF if lo is None else lo, INF if hi is None else hi, UVS[c]) for lo, hi, c in fs)
TORSO_BANDS = franjas(FRANJAS_TORSO)
ARM_BANDS = franjas(FRANJAS_BRAZO)
LEG_BANDS = franjas(FRANJAS_PIERNA)

def cut_poly(poly, z, keep_above):
    out = []
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        ip, iq = ((p[1] >= z) == keep_above), ((q[1] >= z) == keep_above)
        if ip: out.append(p)
        if ip != iq:
            t = (z - p[1]) / (q[1] - p[1]); out.append((p[0] + (q[0] - p[0]) * t, z))
    return out

def cap(bm, axis, value, outward, bands=None):
    """Tapa plana (envolvente de los puntos del corte), pintada por franjas de altura."""
    uv = bm.loops.layers.uv.active
    vs = [v for v in bm.verts if abs(v.co[axis] - value) < 2e-4 and v.is_boundary]
    if len(vs) < 3: return
    a, b = [i for i in range(3) if i != axis]
    h = hull2d([(round(v.co[a], 4), round(v.co[b], 4)) for v in vs])
    if len(h) < 3: return
    if bands is None:
        uvs = [l[uv].uv.copy() for v in vs for l in v.link_loops]
        cols = np.array([texel(u) for u in uvs]); med = np.median(cols, 0)
        bands = ((-INF, INF, uvs[int(np.argmin(((cols - med) ** 2).sum(1)))]),)
    ca, cb = sum(p[0] for p in h) / len(h), sum(p[1] for p in h) / len(h)
    h = [(ca + (p[0] - ca) * 0.985, cb + (p[1] - cb) * 0.985) for p in h]
    for lo, hi, best in bands:
        poly = h
        if lo > -INF: poly = cut_poly(poly, lo, True)
        if hi < INF and poly: poly = cut_poly(poly, hi, False)
        if len(poly) < 3: continue
        nv = []
        for p in poly:
            c = [0, 0, 0]; c[axis] = value - outward * 0.004; c[a], c[b] = p
            nv.append(bm.verts.new(c))
        f = bm.faces.new(nv); f.normal_update()
        if f.normal[axis] * outward < 0: f.normal_flip()
        for l in f.loops: l[uv].uv = best

def tip(boxes, joint, direction, ext, center_x, shrink=0.97):
    """Punta redonda: la malla del otro lado de la articulación, encogida en círculo."""
    zs = [joint + direction * ext * k / 5 for k in (2.4, 4.0)]
    out = []
    lo, hi = (joint, joint + ext) if direction > 0 else (joint - ext, joint)
    bms = [clip((x0, x1, y0, y1, lo, hi), zs) for x0, x1, y0, y1 in boxes]
    near = [abs(v.co.y) for bm in bms for v in bm.verts if abs(v.co.z - joint) < 0.12]
    R = max(np.percentile(near, 90) if near else 0.5, ext * 1.06)
    for bm in bms:
        for v in bm.verts:
            d = abs(v.co.z - joint)
            k = math.sqrt(max(0.0, 1 - (d / R) ** 2))
            v.co.y = max(-R, min(R, v.co.y)) * k * (0.985 if d > 1e-4 else 1.0)
            if d > 1e-4: v.co.x = center_x + (v.co.x - center_x) * shrink
        cap(bm, 2, joint + direction * ext, direction)
        out.append(bm)
    return out

N = (-INF, INF)
R_IN, L_IN = (XA, XC, *N), (XC, -XA, *N)
TORSO = (XA, -XA, *N)
defs = {}   # nombre -> (cajas, puntas, cortes verticales a tapar)
defs["Head"] = ([B(HX0, HX1, NECK, ZH1, HY0, HY1)], [], [])
defs["Hair"] = ([B(-INF, INF, ZH1, INF), B(-INF, HX0, NECK, ZH1), B(HX1, INF, NECK, ZH1),
                 B(HX0, HX1, NECK, ZH1, -INF, HY0), B(HX0, HX1, NECK, ZH1, HY1, INF)], [], [])
defs["UpperTorso"] = ([B(XA, -XA, WAIST, NECK)],
    [([TORSO], WAIST, -1, 0.12, 0.0), ([(HX0 + 0.1, HX1 - 0.1, HY0 + 0.1, HY1 - 0.1)], NECK, 1, 0.1, 0.0, 0.9)], [(XA, -1), (-XA, 1)])
defs["LowerTorso"] = ([B(XA, -XA, HIP, WAIST)],
    [([TORSO], WAIST, 1, 0.12, 0.0), ([TORSO], HIP, -1, 0.15, 0.0, 0.95)], [(XA, -1), (-XA, 1)])
for side, sg in (("Right", -1), ("Left", 1)):
    arm = (-INF, XA) if sg < 0 else (-XA, INF)
    cx = sg * 1.45
    plane = sg * -XA; inn = -sg
    A = (*arm, *N)
    defs[side + "UpperArm"] = ([B(*arm, ELBOW, NECK)], [([A], ELBOW, -1, 0.36, cx)], [(plane, inn)])
    defs[side + "LowerArm"] = ([B(*arm, WRIST, ELBOW)], [([A], ELBOW, 1, 0.36, cx)], [(plane, inn)])
    defs[side + "Hand"] = ([B(*arm, HB, WRIST)], [([A], WRIST, 1, 0.2, cx)], [(plane, inn)])
    leg_in = (XA, XC) if sg < 0 else (XC, -XA)
    leg = (-INF, XC) if sg < 0 else (XC, INF)
    lx = sg * 0.52
    T, LEG = (*leg_in, *N), (*leg, *N)
    defs[side + "UpperLeg"] = ([B(*leg_in, KNEE, HIP), B(*arm, KNEE, HB)],
        [([T], HIP, 1, 0.38, lx), ([LEG], KNEE, -1, 0.38, lx)], [(XC, inn)])
    defs[side + "LowerLeg"] = ([B(*leg, ANKLE, KNEE)], [([LEG], KNEE, 1, 0.38, lx)], [(XC, inn)])
    defs[side + "Foot"] = ([B(*leg, -INF, ANKLE)], [([LEG], ANKLE, 1, 0.15, lx)], [(XC, inn)])

pieces = {}
for name, (boxes, tips, sides) in defs.items():
    parts = []
    bands = TORSO_BANDS if "Torso" in name else LEG_BANDS if ("Leg" in name or "Foot" in name) else ARM_BANDS
    for b in boxes:
        bm = clip(b)
        for x, o in sides: cap(bm, 0, x, o, bands)
        parts.append(bm)
    base = sum(len(bm.faces) for bm in parts)
    for t in tips: parts += tip(*t)
    out = bmesh.new()
    for bm in parts:
        tmp = bpy.data.meshes.new("tmp"); bm.to_mesh(tmp); bm.free(); out.from_mesh(tmp); bpy.data.meshes.remove(tmp)
    bmesh.ops.dissolve_degenerate(out, dist=1e-4, edges=out.edges[:])
    bmesh.ops.triangulate(out, faces=out.faces[:])
    nm = bpy.data.meshes.new(name); out.to_mesh(nm); out.free(); nm.materials.append(mat)
    pieces[name] = nm
    print("TRIS", name, base, "->", len(nm.polygons))
total = sum(len(m.polygons) for m in pieces.values())
print("TOTAL", total, "original", len(me.polygons))
if total > MAX_TRIS: print(f"AVISO: pasa de {MAX_TRIS} triángulos; baja TARGET_TRIS en 1_limpiar.py")
bpy.data.objects.remove(src)
col = bpy.context.scene.collection
for name, m in pieces.items():
    o = bpy.data.objects.new(name, m); col.objects.link(o)
    a = np.array([v.co[:] for v in m.vertices]); c = (a.max(0) + a.min(0)) / 2
    for v in m.vertices: v.co -= mathutils.Vector(c)
    o.location = c
    print("PIEZA", name, "size", (a.max(0) - a.min(0)).round(3), "pos", c.round(3))
model = bpy.data.objects.new("Personaje", None); col.objects.link(model)
for o in col.objects:
    if o.type == "MESH": o.parent = model
bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/partido.blend")
for o in col.objects: o.select_set(o.type == "MESH" or o is model)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/partido.glb", export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
print("LISTO")
