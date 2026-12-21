# Paso 1: limpia el modelo de Hunyuan para Roblox (1 unidad = 1 stud, mira hacia -Y, pies en z=0).
# Uso: blender -b --factory-startup --python 1_limpiar.py -- modelo.glb carpeta_salida [flip]
# "flip" lo gira 180 grados si salió de espaldas. Necesita Python con Pillow en el PATH.
import bpy, bmesh, sys, math, mathutils
args = sys.argv[sys.argv.index("--")+1:]
SRC, OUT, FLIP = args[0], args[1], (args[2] == "flip") if len(args) > 2 else False
HEIGHT = 6.0      # alto total en studs (con el pelo)
TARGET_TRIS = 3500  # partido en piezas queda en unos 10,400 (el tope es 10,742)
TEX = 1024

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh = [o for o in bpy.data.objects if o.type == "MESH"][0]
# quitar padre conservando la transformación y aplicarla
mw = mesh.matrix_world.copy()
mesh.parent = None
mesh.matrix_world = mw
for o in list(bpy.data.objects):
    if o is not mesh:
        bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
if FLIP:
    mesh.rotation_euler[2] += math.pi
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# escala y posición
zs = [v.co.z for v in mesh.data.vertices]
s = HEIGHT / (max(zs) - min(zs))
mesh.scale = (s, s, s)
bpy.ops.object.transform_apply(scale=True)
xs = [v.co.x for v in mesh.data.vertices]; ys = [v.co.y for v in mesh.data.vertices]; zs = [v.co.z for v in mesh.data.vertices]
off = mathutils.Vector(((max(xs)+min(xs))/2, (max(ys)+min(ys))/2, min(zs)))
for v in mesh.data.vertices:
    v.co -= off
# Hunyuan entrega las costuras de la textura con puntos dobles: sin unirlos, al simplificar se abren grietas.
antes = len(mesh.data.vertices)
bm = bmesh.new(); bm.from_mesh(mesh.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
bm.to_mesh(mesh.data); bm.free()
print("STEP puntos", antes, "->", len(mesh.data.vertices), flush=True)
# menos triángulos
tris = sum(len(p.vertices)-2 for p in mesh.data.polygons); print("STEP tris", tris, flush=True)
dec = mesh.modifiers.new("dec", "DECIMATE")
dec.ratio = min(1.0, TARGET_TRIS / tris)
dec.use_collapse_triangulate = True
print("STEP decimate", flush=True); bpy.ops.object.modifier_apply(modifier="dec"); print("STEP decimated", flush=True)
# material: solo el color, textura a 1024 (se reescala fuera de Blender con PIL)
import subprocess
mat = mesh.data.materials[0]
nt = mat.node_tree
bsdf = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
base = bsdf.inputs["Base Color"].links[0].from_node
print("STEP base", base.image.name, flush=True)
for link in list(nt.links):
    if link.to_node == bsdf and link.to_socket.name != "Base Color":
        nt.links.remove(link)
bsdf.inputs["Metallic"].default_value = 0.0
bsdf.inputs["Roughness"].default_value = 0.8
src_png = f"{OUT}/base_2048.png"
base.image.filepath_raw = src_png
base.image.file_format = "PNG"
base.image.save()
print("STEP saved base", flush=True)
small_png = f"{OUT}/base_1024.png"
subprocess.run(["python", "-c",
    f"from PIL import Image; Image.open(r'{src_png}').convert('RGB').resize(({TEX},{TEX}), Image.LANCZOS).save(r'{small_png}')"], check=True)
img = bpy.data.images.load(small_png)
img.pack()
base.image = img
mesh.name = "Personaje"
mesh.data.name = "Personaje"
tris = sum(len(p.vertices)-2 for p in mesh.data.polygons); print("STEP tris", tris, flush=True)
d = mesh.dimensions
print(f"RESULT tris={tris} dims=({d.x:.2f},{d.y:.2f},{d.z:.2f}) tex={tuple(img.size)}")
bpy.ops.export_scene.gltf(filepath=f"{OUT}/limpio.glb", export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/limpio.blend")

# vistas para revisar
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "FLAT"
scene.display.shading.color_type = "TEXTURE"
scene.render.resolution_x = 700; scene.render.resolution_y = 900
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("w") if scene.world is None else scene.world
cam_data = bpy.data.cameras.new("cam"); cam_data.type = "ORTHO"; cam_data.ortho_scale = 7.2
cam = bpy.data.objects.new("cam", cam_data); scene.collection.objects.link(cam); scene.camera = cam
for name, pos in {"frente": (0, -14, 3.0), "espalda": (0, 14, 3.0), "lado": (-14, 0, 3.0), "tres_cuartos": (9, -10, 5.5)}.items():
    cam.location = pos
    direction = mathutils.Vector((0, 0, 3.0)) - mathutils.Vector(pos)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = f"{OUT}/vista_{name}.png"
    bpy.ops.render.render(write_still=True)
