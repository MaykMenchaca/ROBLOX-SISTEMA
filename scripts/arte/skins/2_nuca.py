# Paso 2 (solo si copió la cara en la nuca): repinta la mitad de atrás de la cabeza con la vista de espalda.
# Uso: blender -b --factory-startup --python 2_nuca.py -- carpeta_salida vista_espalda.png altura_cuello
# altura_cuello va en studs (en la skin de prueba, 3.88). La vista lleva fondo liso.
import bpy, sys, numpy as np, mathutils
OUT = sys.argv[sys.argv.index("--")+1]
VIEW = sys.argv[sys.argv.index("--")+2]
NECK_Z = float(sys.argv[sys.argv.index("--")+3])
bpy.ops.wm.open_mainfile(filepath=f"{OUT}/limpio.blend")
mesh = bpy.data.objects["Personaje"]
me = mesh.data
mat = me.materials[0]
bsdf = [n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0]
tex_node = bsdf.inputs["Base Color"].links[0].from_node
tex_img = bpy.data.images.load(f"{OUT}/base_1024.png")  # siempre desde la textura limpia
TW, TH = tex_img.size
tex = np.empty(TW*TH*4, np.float32); tex_img.pixels.foreach_get(tex); tex = tex.reshape(TH, TW, 4)
vimg = bpy.data.images.load(VIEW)
VW, VH = vimg.size
view = np.empty(VW*VH*4, np.float32); vimg.pixels.foreach_get(view); view = view.reshape(VH, VW, 4)[::-1]  # fila 0 = arriba
# caja del personaje en la vista (lo que no se parece al color de la esquina)
corner = view[2, 2, :3]
fg = np.abs(view[..., :3] - corner).sum(-1) > 0.12
ys, xs = np.where(fg)
bx0, bx1, by0, by1 = xs.min(), xs.max(), ys.min(), ys.max()
co = np.array([v.co[:] for v in me.vertices])
xmin, xmax, zmax = co[:, 0].min(), co[:, 0].max(), co[:, 2].max()
print("VIEWBOX", bx0, bx1, by0, by1, "MESH", xmin, xmax, zmax, flush=True)
def to_view(p):
    px = bx1 - (p[..., 0] - xmin) / (xmax - xmin) * (bx1 - bx0)   # de espalda: +x va a la izquierda
    py = by1 - p[..., 2] / zmax * (by1 - by0)
    return px, py
uv = me.uv_layers.active.data
count = 0
for poly in me.polygons:
    if poly.normal.y < 0.25 or poly.center.z < NECK_Z or poly.center.y < -0.1 or len(poly.vertices) != 3:
        continue
    count += 1
    P = np.array([me.vertices[i].co[:] for i in poly.vertices])
    U = np.array([uv[li].uv[:] for li in poly.loop_indices]) * [TW, TH]
    x0, y0 = np.floor(U.min(0)).astype(int) - 1
    x1, y1 = np.ceil(U.max(0)).astype(int) + 1
    gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, TW - 1) + 1), np.arange(max(y0, 0), min(y1, TH - 1) + 1))
    pts = np.stack([gx + 0.5, gy + 0.5], -1).reshape(-1, 2)
    a, b, c = U
    m = np.array([[b[0]-a[0], c[0]-a[0]], [b[1]-a[1], c[1]-a[1]]])
    if abs(np.linalg.det(m)) < 1e-9:
        continue
    l12 = (pts - a) @ np.linalg.inv(m).T
    l0 = 1 - l12.sum(1)
    inside = (l12[:, 0] >= -0.08) & (l12[:, 1] >= -0.08) & (l0 >= -0.08)
    if not inside.any():
        continue
    bar = np.column_stack([l0, l12])[inside]
    p3 = bar @ P
    px, py = to_view(p3)
    px = np.clip(px, 0, VW - 1).astype(int); py = np.clip(py, 0, VH - 1).astype(int)
    col = view[py, px]
    keep = fg[py, px]
    tx = pts[inside][:, 0].astype(int); ty = pts[inside][:, 1].astype(int)
    tex[ty[keep], tx[keep], :3] = col[keep, :3]
print("FACES", count, flush=True)
tex_img.pixels.foreach_set(tex.ravel())
tex_img.update()
tex_img.filepath_raw = f"{OUT}/base_1024_fixed.png"; tex_img.file_format = "PNG"; tex_img.save()
fixed = bpy.data.images.load(f"{OUT}/base_1024_fixed.png", check_existing=False)
fixed.pack()
old = tex_node.image
tex_node.image = fixed
if old and old.users == 0: bpy.data.images.remove(old)
mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
bpy.ops.export_scene.gltf(filepath=f"{OUT}/limpio.glb", export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/limpio.blend")
