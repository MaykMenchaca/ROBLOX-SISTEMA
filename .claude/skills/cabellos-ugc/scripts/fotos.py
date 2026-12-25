"""Fotos del cabello puesto en el maniquí.

Uso: blender -b carpeta/cabello.blend --python fotos.py -- carpeta color:vista,vista… [color:vista…]
Vistas: frente, diagonal, lado, atras, atras_diagonal, arriba, cara y malla (solo las líneas). Deja fotos/<color>_<vista>.png.
Todo en un solo Blender: abrir varios a la vez tarda más del doble.
"""
import math, os, sys
import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
CARPETA, PEDIDO, ALTO = os.path.abspath(a[0]), [q.split(":") for q in a[1:]], 620
S = bpy.context.scene
ob = bpy.data.objects["Cabello"]
os.makedirs(os.path.join(CARPETA, "fotos"), exist_ok=True)


def material(nombre, color=None, brilla=0.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.10
    if color:
        b.inputs["Base Color"].default_value = (*color, 1)
    if brilla:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = brilla
    return m, b


pelo, nodo = material("pelo")
tex = pelo.node_tree.nodes.new("ShaderNodeTexImage")
pelo.node_tree.links.new(tex.outputs[0], nodo.inputs["Base Color"])
ob.data.materials.clear()
ob.data.materials.append(pelo)
piel, ojo = material("piel", (0.70, 0.68, 0.67))[0], material("ojo", (0.02, 0.015, 0.03))[0]
cuerpo = [o for o in bpy.data.objects if o.get("maniqui")]
for o in cuerpo:
    o.data.materials.clear()
    o.data.materials.append(ojo if o.name.startswith("ojo") else piel)

w = S.world or bpy.data.worlds.new("w")
S.world, w.use_nodes = w, True
fondo = w.node_tree.nodes["Background"]
fondo.inputs[0].default_value, fondo.inputs[1].default_value = (0.80, 0.81, 0.86, 1), 0.62
for lugar, fuerza, grande in (((-3, -5, 6), 1.9, 0.35), ((4, -3, 2), 0.55, 0.6), ((1, 5, 5), 1.3, 0.4)):
    l = bpy.data.lights.new("sol", "SUN")
    l.energy, l.angle = fuerza, grande
    o = bpy.data.objects.new("sol", l)
    o.rotation_euler = (-Vector(lugar)).to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(o)
cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
S.collection.objects.link(cam)
S.camera = cam
cam.data.type = "ORTHO"
S.view_settings.view_transform = "Standard"
motores = [i.identifier for i in S.render.bl_rna.properties["engine"].enum_items]
S.render.engine = next(m for m in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT") if m in motores)
S.eevee.taa_render_samples = 8
S.render.image_settings.file_format = "PNG"

# Lo que siempre tiene que caber: todo el cabello, la cabeza y el arranque de los hombros.
PUNTOS = [v.co.copy() for v in ob.data.vertices] + [Vector((x, y, z)) for x in (-0.6, 0.6) for y in (-0.6, 0.6) for z in (-0.8, 0.6)]
FORMATO = 0.80
GIRO = {"frente": (0, 3), "diagonal": (35, 10), "lado": (90, 3), "atras": (180, 5), "atras_diagonal": (215, 12), "arriba": (15, 58), "cara": (0, 3), "malla": (30, 10)}


def cuadro(vista):
    """Hacia dónde mira la cámara, el centro de lo que se ve y qué tan grande tiene que ser la foto."""
    g, e = (math.radians(q) for q in GIRO[vista])
    d = Vector((math.sin(g) * math.cos(e), -math.cos(g) * math.cos(e), math.sin(e)))
    if vista == "cara":
        return d, Vector((0, 0, 0.15)), 2.35
    der = (-d).cross(Vector((0, 0, 1))).normalized()
    arr = der.cross(-d)
    u, v = [p.dot(der) for p in PUNTOS], [p.dot(arr) for p in PUNTOS]
    return d, der * (min(u) + max(u)) / 2 + arr * (min(v) + max(v)) / 2, max(max(v) - min(v), (max(u) - min(u)) / FORMATO) + 0.25


# La misma escala en todas las vistas, para poder compararlas entre sí.
ESCALA = max((cuadro(v)[2] for _, q in PEDIDO for v in q.split(",") if v != "cara"), default=2.35)


def foto(nombre, vista):
    d, centro, esc = cuadro(vista)
    cam.data.ortho_scale = esc if vista == "cara" else ESCALA
    cam.location = centro + d * 12
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    S.render.resolution_y = ALTO
    S.render.resolution_x = int(ALTO * (0.92 if vista == "cara" else FORMATO))
    S.render.filepath = os.path.join(CARPETA, "fotos", f"{nombre}_{vista}.png")
    bpy.ops.render.render(write_still=True)


for color, vistas in PEDIDO:
    tex.image = bpy.data.images.load(os.path.join(CARPETA, f"tex_{color}.png"))
    for vista in vistas.split(","):
        if vista != "malla":
            foto(color, vista)
if any("malla" in v for _, v in PEDIDO):
    for o in cuerpo:
        o.hide_render = True
    ob.data.materials.append(material("linea", (1.0, 0.55, 0.12), 1.0)[0])
    pelo.node_tree.links.remove(nodo.inputs["Base Color"].links[0])
    nodo.inputs["Base Color"].default_value = (0.035, 0.035, 0.04, 1)
    wf = ob.modifiers.new("lineas", "WIREFRAME")
    wf.thickness, wf.use_replace, wf.material_offset, wf.use_even_offset = 0.008, False, 1, False
    foto("lineas", "malla")
