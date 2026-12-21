# Paso 4: dobla las articulaciones como en el juego para ver si aparecen huecos.
# Uso: blender -b --factory-startup --python 4_poses.py -- carpeta_salida
# revisar.sh corre los pasos 3 y 4 y junta las 9 fotos en pose_hoja.png.
import bpy, sys, math, mathutils
from mathutils import Matrix, Vector
OUT = sys.argv[sys.argv.index("--")+1]
bpy.ops.wm.open_mainfile(filepath=f"{OUT}/partido.blend")
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.world = scene.world or bpy.data.worlds.new("w"); scene.world.color = (0.05, 0.35, 0.35)
sh = scene.display.shading; sh.background_type = "WORLD"; sh.light = "FLAT"; sh.color_type = "TEXTURE"; sh.show_backface_culling = True
scene.render.resolution_x = 600; scene.render.resolution_y = 760
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cd.ortho_scale = 6.9
cam = bpy.data.objects.new("cam", cd); scene.collection.objects.link(cam); scene.camera = cam
O = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
base = {n: o.matrix_world.copy() for n, o in O.items()}
def rot(p, deg): return Matrix.Translation(Vector(p)) @ Matrix.Rotation(math.radians(deg), 4, "X") @ Matrix.Translation(-Vector(p))
def pose(hip, knee, sho, elb):
    for n, o in O.items(): o.matrix_world = base[n]
    for side, sg in (("Right", 1), ("Left", -1)):
        h, k, s_, e = hip * sg if hip > 20 else hip, knee, sho * sg if sho < 60 else sho, elb
        H = rot((0, 0, 2.0), -h); Kn = H @ rot((0, 0, 1.178), k)
        O[side+"UpperLeg"].matrix_world = H @ base[side+"UpperLeg"]
        for n in ("LowerLeg", "Foot"): O[side+n].matrix_world = Kn @ base[side+n]
        Sm = rot((0, 0, 3.763), -s_); E = Sm @ rot((0, 0, 3.035), -e)
        O[side+"UpperArm"].matrix_world = Sm @ base[side+"UpperArm"]
        for n in ("LowerArm", "Hand"): O[side+n].matrix_world = E @ base[side+n]
poses = {"quieto": (8, 15, 3, 8), "corre": (40, 45, 45, 50), "agarra": (10, 20, 85, 10)}
views = {"f": (0, -14, 3.0), "t": (9, -10, 5.0), "a": (-7, 12, 5.0)}
for pn, p in poses.items():
    pose(*p); bpy.context.view_layer.update()
    for vn, pos in views.items():
        cam.location = pos
        cam.rotation_euler = (Vector((0, 0, 2.9)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = f"{OUT}/pose_{pn}_{vn}.png"; bpy.ops.render.render(write_still=True)
