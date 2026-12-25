"""Saca cabello.glb (una sola malla con su textura) para Archivo > Importar de Studio, y roblox.json con el punto de agarre.

Uso: blender -b carpeta/cabello.blend --python exporta.py -- carpeta color
"""
import json, os, sys
import bpy

CARPETA, COLOR = sys.argv[sys.argv.index("--") + 1:][:2]
ob = bpy.data.objects["Cabello"]
for o in list(bpy.data.objects):
    if o is not ob:
        bpy.data.objects.remove(o)
m = bpy.data.materials.new("Cabello")
m.use_nodes = True
t = m.node_tree.nodes.new("ShaderNodeTexImage")
t.image = bpy.data.images.load(os.path.join(CARPETA, f"tex_{COLOR}.png"))
b = m.node_tree.nodes["Principled BSDF"]
b.inputs["Roughness"].default_value = 1
m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
ob.data.materials.clear()
ob.data.materials.append(m)
bpy.ops.export_scene.gltf(filepath=os.path.join(CARPETA, "cabello.glb"), export_format="GLB", export_yup=True, export_animations=False)
lo, hi = [[f(v.co[k] for v in ob.data.vertices) for k in range(3)] for f in (min, max)]
c = [(x + y) / 2 for x, y in zip(lo, hi)]
# En Roblox el personaje mira hacia -Z: (x, y, z) de Blender pasa a (-x, z, y). HairAttachment está a 0.59 arriba del centro de la cabeza.
json.dump({"tamano": [round(hi[0] - lo[0], 4), round(hi[2] - lo[2], 4), round(hi[1] - lo[1], 4)],
           "HairAttachment_en_la_malla": [round(c[0], 4), round(0.59 - c[2], 4), round(-c[1], 4)]}, open(os.path.join(CARPETA, "roblox.json"), "w"), indent=1)
