# Blender sin ventana: dibuja los cuadros de 3 efectos (destello, onda, humo).
# Geometría propia por cuadro, color y transparencia por vértice, luz propia (emisión).
import bpy, bmesh, math, os, random, sys

OUT = sys.argv[sys.argv.index("--") + 1]
WHAT = sys.argv[sys.argv.index("--") + 2]
SIZE, FRAMES = 256, 16

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 24
sc.cycles.use_denoising = False
sc.cycles.transparent_max_bounces = 64
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = SIZE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"
cam = bpy.data.cameras.new("cam")
cam.type = "ORTHO"
cam.ortho_scale = 2.0
co = bpy.data.objects.new("cam", cam)
co.location = (0, 0, 10)
sc.collection.objects.link(co)
sc.camera = co


def vertex_material():
    m = bpy.data.materials.new("vcol")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    a = n.new("ShaderNodeVertexColor")
    a.layer_name = "Col"
    e = n.new("ShaderNodeEmission")
    t = n.new("ShaderNodeBsdfTransparent")
    x = n.new("ShaderNodeMixShader")
    o = n.new("ShaderNodeOutputMaterial")
    l.new(a.outputs["Color"], e.inputs["Color"])
    l.new(a.outputs["Alpha"], x.inputs["Fac"])
    l.new(t.outputs[0], x.inputs[1])
    l.new(e.outputs[0], x.inputs[2])
    l.new(x.outputs[0], o.inputs["Surface"])
    return m


def noise_dissolve(m, scale, threshold, seed):
    """Se come el material con un ruido: deja huecos donde el ruido < threshold."""
    n, l = m.node_tree.nodes, m.node_tree.links
    out = next(x for x in n if x.type == "OUTPUT_MATERIAL")
    src = out.inputs["Surface"].links[0].from_socket
    g = n.new("ShaderNodeTexCoord")
    ns = n.new("ShaderNodeTexNoise")
    ns.noise_dimensions = "4D"
    ns.inputs["W"].default_value = seed
    ns.inputs["Scale"].default_value = scale
    ns.inputs["Detail"].default_value = 3
    mr = n.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = threshold - 0.03
    mr.inputs["From Max"].default_value = threshold + 0.03
    t = n.new("ShaderNodeBsdfTransparent")
    x = n.new("ShaderNodeMixShader")
    l.new(g.outputs["Object"], ns.inputs["Vector"])
    l.new(ns.outputs["Fac"] if "Fac" in ns.outputs else ns.outputs[0], mr.inputs["Value"])
    l.new(mr.outputs[0], x.inputs["Fac"])
    l.new(t.outputs[0], x.inputs[1])
    l.new(src, x.inputs[2])
    l.new(x.outputs[0], out.inputs["Surface"])


def mesh_object(build, mat):
    me = bpy.data.meshes.new("m")
    bm = bmesh.new()
    col = bm.verts.layers.float_color.new("Col")
    build(bm, col)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new("o", me)
    sc.collection.objects.link(ob)
    return ob


def clear():
    for o in [o for o in sc.collection.objects if o != co]:
        bpy.data.objects.remove(o, do_unlink=True)


def v(bm, col, x, y, z, b, a):
    p = bm.verts.new((x, y, z))
    p[col] = (b, b, b, a)
    return p


def ease(t):
    return 1 - (1 - t) ** 3


# ---------- 1. Destello: estrella de picos que sale disparada y se afila ----------
def flash(f):
    t = f / (FRAMES - 1)
    rnd = random.Random(7)
    grow = ease(min(1, t * 2.2 + 0.25))
    hollow = max(0.0, (t - 0.16) / 0.84) ** 1.35  # la punta de atrás persigue a la de adelante
    fade = 1 if t < 0.65 else max(0, 1 - (t - 0.65) / 0.38)

    def build(bm, col):
        n = 27
        for i in range(n):
            a = 2 * math.pi * (i + rnd.uniform(-0.32, 0.32)) / n
            long = 1.0 if i % 3 == 0 else rnd.uniform(0.42, 0.8)
            r1 = 0.9 * long * grow
            r0 = r1 * (1 - (1 - hollow) ** 2) * 0.9
            w = (0.085 if i % 3 == 0 else 0.055) * (1 - t) ** 0.7 + 0.008
            mid = r0 + (r1 - r0) * 0.3
            dx, dy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
            z = i * 0.002
            back = v(bm, col, dx * r0, dy * r0, z, 1, fade)
            left = v(bm, col, dx * mid + px * w, dy * mid + py * w, z, 0.55, fade)
            right = v(bm, col, dx * mid - px * w, dy * mid - py * w, z, 0.55, fade)
            core = v(bm, col, dx * mid, dy * mid, z, 1, fade)
            tip = v(bm, col, dx * r1, dy * r1, z, 0.35, fade * 0.9)
            for tri in ((back, right, core), (back, core, left), (core, right, tip), (left, core, tip)):
                bm.faces.new(tri)
        # Núcleo blanco: crece un instante y se abre como anillo fino.
        if t < 0.55:
            k = t / 0.55
            ro = 0.2 + 0.3 * ease(k)
            ri = ro * ease(max(0, (k - 0.15) / 0.85)) * 0.97
            seg = 48
            prev = None
            first = None
            for s in range(seg + 1):
                a = 2 * math.pi * s / seg
                wob = 1 + 0.05 * math.sin(5 * a + 1)
                o = v(bm, col, math.cos(a) * ro * wob, math.sin(a) * ro * wob, 0.3, 0.8, 1 - k * 0.4)
                q = v(bm, col, math.cos(a) * ri * wob, math.sin(a) * ri * wob, 0.3, 1, 1 - k * 0.4)
                if prev:
                    bm.faces.new((prev[0], o, q, prev[1]))
                prev = (o, q)

    mesh_object(build, vertex_material())


# ---------- 2. Onda: aro con borde nítido, cola suave y que se deshace ----------
def ring(f):
    t = f / (FRAMES - 1)
    rnd = random.Random(3)
    ph = [rnd.uniform(0, 6.28) for _ in range(5)]
    ro = 0.16 + 0.74 * ease(t)
    width = 0.30 * (1 - t) ** 0.9 + 0.02

    def build(bm, col):
        seg, rows = 160, 6
        grid = []
        for s in range(seg):
            a = 2 * math.pi * s / seg
            wob = 1 + 0.018 * math.sin(7 * a + ph[0]) + 0.013 * math.sin(13 * a + ph[1])
            tail = 1 + 0.5 * math.sin(9 * a + ph[2]) * math.sin(4 * a + ph[3])
            row = []
            for r in range(rows):
                k = r / (rows - 1)  # 0 = borde de afuera
                rad = ro * wob - width * tail * k * min(1, ro / 0.5)
                b = 1 if r <= 1 else 0.75 - 0.5 * k
                al = (1 if r <= 1 else (1 - k) ** 1.3) * (1 - t ** 4)
                row.append(v(bm, col, math.cos(a) * max(rad, 0), math.sin(a) * max(rad, 0), 0, b, al))
            grid.append(row)
        for s in range(seg):
            p, q = grid[s], grid[(s + 1) % seg]
            for r in range(rows - 1):
                bm.faces.new((p[r], q[r], q[r + 1], p[r + 1]))

    m = vertex_material()
    if t > 0.3:
        noise_dissolve(m, 5, 0.22 + 0.32 * (t - 0.3) / 0.7, 2.0)
    mesh_object(build, m)


# ---------- 3. Humo de caricatura: bolas con dos tonos que se deshacen ----------
def toon_material():
    m = bpy.data.materials.new("toon")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    g = n.new("ShaderNodeNewGeometry")
    d = n.new("ShaderNodeVectorMath")
    d.operation = "DOT_PRODUCT"
    d.inputs[1].default_value = (-0.45, 0.65, 0.61)
    r = n.new("ShaderNodeValToRGB")
    r.color_ramp.interpolation = "EASE"
    e0, e1 = r.color_ramp.elements
    e0.position, e0.color = 0.10, (0.22, 0.22, 0.22, 1)
    e1.position, e1.color = 0.24, (0.55, 0.55, 0.55, 1)
    for pos, c in ((0.62, 0.55), (0.74, 1.0)):
        e = r.color_ramp.elements.new(pos)
        e.color = (c, c, c, 1)
    em = n.new("ShaderNodeEmission")
    o = n.new("ShaderNodeOutputMaterial")
    l.new(g.outputs["Normal"], d.inputs[0])
    l.new(d.outputs["Value"], r.inputs["Fac"])
    l.new(r.outputs["Color"], em.inputs["Color"])
    l.new(em.outputs[0], o.inputs["Surface"])
    return m


def puff(f):
    t = f / (FRAMES - 1)
    rnd = random.Random(11)
    m = toon_material()
    if t > 0.12:
        noise_dissolve(m, 1.7, 0.26 + 0.40 * ((t - 0.12) / 0.88) ** 0.9, 5.0 + t * 0.4)
    for i in range(9):
        a = 2 * math.pi * i / 8 + rnd.uniform(-0.15, 0.15)
        far = 0 if i == 0 else rnd.uniform(0.42, 0.56)
        dist = far * ease(min(1, 0.25 + t * 1.2))
        rad = rnd.uniform(0.22, 0.31) * (0.45 + 0.75 * ease(min(1, t * 2.2 + 0.1))) * (1 - 0.25 * t)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=rad,
            location=(math.cos(a) * dist, math.sin(a) * dist + 0.1 * t, rnd.uniform(-0.15, 0.15)))
        ob = bpy.context.object
        for p in ob.data.polygons:
            p.use_smooth = True
        ob.data.materials.append(m)


DRAW = {"flash": flash, "ring": ring, "puff": puff}[WHAT]
os.makedirs(OUT, exist_ok=True)
for f in range(FRAMES):
    clear()
    DRAW(f)
    sc.render.filepath = os.path.join(OUT, f"{WHAT}_{f:02d}.png")
    bpy.ops.render.render(write_still=True)
