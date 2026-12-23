"""Paso 3 (Blender): fotos planas para comparar con el dibujo, de cerca con luz, y doblado como en Roblox.

Uso: blender -b --factory-startup --python 3_fotos.py -- carpeta [otro.glb]
Con otro.glb solo saca las fotos de cerca de ese modelo (fotos/otro_*.png), para compararlo.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

CADERA, RODILLA, HOMBRO, CODO = 2.0, 1.178, 3.763, 3.035  # iguales a comun.py

arg = sys.argv[sys.argv.index("--") + 1 :]
OUT, OTRO = arg[0], arg[1] if len(arg) > 1 else None
FOTOS = os.path.join(os.path.abspath(OUT), "fotos")
os.makedirs(FOTOS, exist_ok=True)
C = json.load(open(os.path.join(OUT, "personaje.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=OTRO or os.path.join(OUT, "modelo.glb"))
S = bpy.context.scene
S.render.engine = "BLENDER_WORKBENCH"
S.view_settings.view_transform = "Standard"
sh = S.display.shading
sh.color_type, sh.background_type, sh.show_backface_culling = "TEXTURE", "VIEWPORT", True
cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
S.collection.objects.link(cam)
S.camera = cam


def foto(nombre, giro, alza, z, escala, luz="STUDIO", fondo=(0.62, 0.62, 0.62), tam=(620, 620)):
    a, e = math.radians(giro), math.radians(alza)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.data.type, cam.data.ortho_scale = "ORTHO", escala
    cam.location, cam.rotation_euler = Vector((0, 0, z)) + d * 30, (-d).to_track_quat("-Z", "Y").to_euler()
    sh.light, sh.background_color = luz, fondo
    S.display.render_aa = "OFF" if luz == "FLAT" else "8"  # sin mezclar el fondo rosa en la orilla
    S.render.resolution_x, S.render.resolution_y = tam
    S.render.filepath = os.path.join(FOTOS, nombre + ".png")
    bpy.ops.render.render(write_still=True)


mitad = (C["cabeza"]["menton"] + C["cabeza"]["alto"]) / 2
pre = "otro_" if OTRO else ""
for i, (g, e) in enumerate(((0, 3), (35, 8), (-35, 8), (90, 5))):
    foto(f"{pre}cerca{i}", g, e, mitad, 2.6)
if OTRO:
    sys.exit()
for v, g in (("F", 0), ("R", -90), ("B", 180), ("L", 90)):
    foto(f"plano_{v}", g, 0, 3.5, 7, "FLAT", (1, 0, 1), (700, 700))  # 100 píxeles por stud

O = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
base = {n: o.matrix_world.copy() for n, o in O.items()}


def rot(z, grados):
    return Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.radians(grados), 4, "X") @ Matrix.Translation((0, 0, -z))


# cadera y rodilla / hombro y codo, en grados, para derecha e izquierda
POSES = {"quieto": ((-8, 15, -3, -8), (-8, 15, -3, -8)), "corre": ((-45, 50, 45, -50), (40, 45, -45, -50)), "agarra": ((-10, 20, -85, -10), (10, 20, -85, -10))}
for nombre, pose in POSES.items():
    for lado, (c, r, h, k) in zip(("Right", "Left"), pose):
        pierna, brazo = rot(CADERA, c), rot(HOMBRO, h)
        for pieza, m in (("UpperLeg", pierna), ("LowerLeg", pierna @ rot(RODILLA, r)), ("Foot", pierna @ rot(RODILLA, r)), ("UpperArm", brazo), ("LowerArm", brazo @ rot(CODO, k)), ("Hand", brazo @ rot(CODO, k))):
            O[lado + pieza].matrix_world = m @ base[lado + pieza]
    bpy.context.view_layer.update()
    foto(f"pose_{nombre}_frente", 35, 12, 3.1, 7)
    foto(f"pose_{nombre}_atras", 215, 12, 3.1, 7)
