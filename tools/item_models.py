# Item models for Attract an Animal: the 15 plants (bait) and 16 rods, built live in the owner's
# Blender through Blender MCP (owner brief 2026-12-02, reference sheets = design targets only).
#
# Style: clean low-poly, faceted (flat shading), broad colour regions. Every item is ONE mesh with
# ONE material that samples a shared palette texture (each face's UVs sit in the centre of its
# colour swatch), so colours survive the Roblox FBX import exactly. Glowing accents are a second
# mesh "<Item>_Neon" in the same FBX (set Material = Neon on it in Studio).
# Units: 1 Blender unit = 1 stud. Plants: bottom-centre pivot (ground at z = 0). Rods: origin at
# the middle of the grip, rod along -Y (front), tip curving up, reel on the -X side; grip end and
# tip coordinates go into manifest.json for the Studio tip attachment.
#
# Use from Blender MCP (execute_blender_code):
#   import runpy; I = runpy.run_path(r"<project>/tools/item_models.py")
#   I["build"](["Plant_01_Carrot"]) ; I["export"]([...]) ; I["icons"]([...]) ; I["check"]([...])
#   I["save_blend"]()  (writes only the AAA_Items scene to assets/source/items/)
import bpy, bmesh, os, json, math, random
from math import pi, sin, cos, radians
from mathutils import Vector, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPORT = os.path.join(ROOT, 'assets', 'export', 'items')
SOURCE = os.path.join(ROOT, 'assets', 'source', 'items')
SCENE = 'AAA_Items'
GRID = 32          # palette swatches per row / column (32 x 32 = 1024 colours, 256 px texture)
SW = 8             # swatch size in pixels


# ---------------------------------------------------------------- scene, palette, materials
def scene():
    sc = bpy.data.scenes.get(SCENE)
    if not sc:
        sc = bpy.data.scenes.new(SCENE)
        sc.unit_settings.system = 'METRIC'
    for name in ('Plants', 'Rods'):
        if name not in sc.collection.children:
            c = bpy.data.collections.get('AAA_' + name) or bpy.data.collections.new('AAA_' + name)
            if c.name not in sc.collection.children:
                sc.collection.children.link(c)
    return sc


def palette():
    sc = scene()
    return list(sc.get('item_palette', []))


def pal_index(hexcol):
    sc = scene()
    pal = list(sc.get('item_palette', []))
    hexcol = hexcol.lower().lstrip('#')
    if hexcol not in pal:
        pal.append(hexcol)
        assert len(pal) <= GRID * GRID, 'palette full'
        sc['item_palette'] = pal
    return pal.index(hexcol)


def palette_image():
    pal = palette()
    size = GRID * SW
    img = bpy.data.images.get('AAA_ItemPalette')
    if not img or img.size[0] != size:
        if img:
            bpy.data.images.remove(img)
        img = bpy.data.images.new('AAA_ItemPalette', size, size, alpha=False)
    px = [0.0] * (size * size * 4)
    for i, h in enumerate(pal):
        r, g, b = (int(h[k:k + 2], 16) / 255 for k in (0, 2, 4))
        cx, cy = i % GRID, i // GRID
        for y in range(SW):
            row = size - 1 - (cy * SW + y)
            for x in range(SW):
                o = (row * size + cx * SW + x) * 4
                px[o:o + 4] = (r, g, b, 1.0)
    img.pixels[:] = px
    for name in ('AAA_ItemPalette', 'AAA_ItemGlow'):  # re-point materials if the image was recreated
        mat = bpy.data.materials.get(name)
        if mat and mat.node_tree:
            for nd in mat.node_tree.nodes:
                if nd.type == 'TEX_IMAGE':
                    nd.image = img
    os.makedirs(EXPORT, exist_ok=True)
    img.filepath_raw = os.path.join(EXPORT, 'items_palette.png')
    img.file_format = 'PNG'
    img.save()
    return img


def material(glow):
    name = 'AAA_ItemGlow' if glow else 'AAA_ItemPalette'
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.get('AAA_ItemPalette') or palette_image()
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.55 if not glow else 0.4
    if glow:
        for k in ('Emission Color', 'Emission'):
            if k in bsdf.inputs:
                nt.links.new(tex.outputs['Color'], bsdf.inputs[k])
                break
        bsdf.inputs['Emission Strength'].default_value = 2.5
    return m


# ---------------------------------------------------------------- mesh builder
class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.pal = self.bm.faces.layers.int.new('pal')

    def _tag(self, faces, key):
        i = pal_index(key)
        for f in faces:
            f[self.pal] = i

    def _faces_of(self, verts):
        fs = set()
        for v in verts:
            fs.update(v.link_faces)
        return fs

    def box(self, centre, size, key, rot=None):
        M = Matrix.Translation(Vector(centre)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1))
        r = bmesh.ops.create_cube(self.bm, size=1.0, matrix=M)
        self._tag(self._faces_of(r['verts']), key)

    def cyl(self, p0, p1, r0, r1, seg, key, twist=0.0):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        M = Matrix.Translation((p0 + p1) / 2) @ q.to_matrix().to_4x4() @ Matrix.Rotation(twist, 4, 'Z')
        r = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=seg,
                                  radius1=r0, radius2=r1, depth=d.length, matrix=M)
        self._tag(self._faces_of(r['verts']), key)

    def ball(self, centre, radius, key, subdiv=1, scale=(1, 1, 1), rot=None):
        """Faceted ball. `key` = one colour, or (light, mid, dark) shaded by face direction."""
        M = Matrix.Translation(Vector(centre)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*scale, 1))
        r = bmesh.ops.create_icosphere(self.bm, subdivisions=subdiv, radius=radius, matrix=M)
        faces = self._faces_of(r['verts'])
        if isinstance(key, (tuple, list)):
            light, mid, dark = key
            for f in faces:
                f.normal_update()
                z = f.normal.z
                self._tag([f], light if z > 0.45 else dark if z < -0.3 else mid)
        else:
            self._tag(faces, key)

    def sweep(self, pts, radii, seg, keys, rot0=0.0, up=(0, 0, 1), shape=None):
        """Tube through pts (parallel-transport frames), one colour key per segment or one for all.
        `shape` = optional per-vertex radius multipliers around the ring (e.g. a star profile)."""
        shape = shape or [1.0] * seg
        pts = [Vector(p) for p in pts]
        n = len(pts)
        keys = keys if isinstance(keys, (list, tuple)) else [keys] * (n - 1)
        tan = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
        ref = Vector(up)
        nrm = (ref - tan[0] * ref.dot(tan[0]))
        if nrm.length < 1e-4:
            nrm = Vector((1, 0, 0)) - tan[0] * tan[0].x
        nrm.normalize()
        rings = []
        for i in range(n):
            t = tan[i]
            nrm = (nrm - t * nrm.dot(t)).normalized()
            b = t.cross(nrm)
            rings.append([self.bm.verts.new(pts[i] + (nrm * cos(rot0 + 2 * pi * k / seg) + b * sin(rot0 + 2 * pi * k / seg)) * radii[i] * shape[k])
                          for k in range(seg)])
        for i in range(n - 1):
            fs = [self.bm.faces.new((rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]))
                  for k in range(seg)]
            self._tag(fs, keys[i])
        self._tag([self.bm.faces.new(list(reversed(rings[0])))], keys[0])
        self._tag([self.bm.faces.new(rings[-1])], keys[-1])

    def loop(self, pts, plane_n, r, seg, key):
        """Closed tube through a planar closed curve (no seam twist)."""
        pts = [Vector(p) for p in pts]
        n, pn = len(pts), Vector(plane_n).normalized()
        rings = []
        for i in range(n):
            t = (pts[(i + 1) % n] - pts[i - 1]).normalized()
            out = t.cross(pn).normalized()
            rings.append([self.bm.verts.new(pts[i] + (out * cos(2 * pi * k / seg) + pn * sin(2 * pi * k / seg)) * r) for k in range(seg)])
        fs = []
        for i in range(n):
            a, b = rings[i], rings[(i + 1) % n]
            fs += [self.bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k])) for k in range(seg)]
        self._tag(fs, key)

    def ring(self, centre, axis, R, r, key, seg=10, seg2=4):
        axis = Vector(axis).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        pts = [Vector(centre) + (u * cos(2 * pi * k / seg) + v * sin(2 * pi * k / seg)) * R for k in range(seg)]
        self.loop(pts, axis, r, seg2, key)

    def leaf(self, base, tip, width, key, key2=None, up=(0, 0, 1), fold=0.35):
        base, tip = Vector(base), Vector(tip)
        d = tip - base
        dn = d.normalized()
        side = dn.cross(Vector(up))
        if side.length < 1e-4:
            side = dn.cross(Vector((1, 0, 0)))
        side.normalize()
        nrm = side.cross(dn).normalized()
        V = self.bm.verts.new
        b, t = V(base), V(tip)
        l, r = V(base + d * 0.38 + side * width), V(base + d * 0.38 - side * width)
        q1, q2 = V(base + d * 0.72 + side * width * 0.6), V(base + d * 0.72 - side * width * 0.6)
        top, bot = V(base + d * 0.45 + nrm * width * fold), V(base + d * 0.45 - nrm * width * fold * 0.45)
        ring = [b, l, q1, t, q2, r]
        up_f = [self.bm.faces.new((ring[k], ring[(k + 1) % 6], top)) for k in range(6)]
        dn_f = [self.bm.faces.new((ring[(k + 1) % 6], ring[k], bot)) for k in range(6)]
        self._tag(up_f, key)
        self._tag(dn_f, key2 or key)

    def prism(self, base, tip, radius, key, sides=6, twist=0.0):
        """Pointed crystal: a short prism body + pyramid point (one closed piece)."""
        base, tip = Vector(base), Vector(tip)
        body_end = base + (tip - base) * 0.55
        self.cyl(base, body_end, radius * 0.8, radius, sides, key, twist)
        self.cyl(body_end, tip, radius, 0.0005, sides, key, twist)

    def to_object(self, name, coll, glow=False):
        bm = self.bm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        uv = bm.loops.layers.uv.new('UVMap')
        for f in bm.faces:
            i = f[self.pal]
            c = ((i % GRID + 0.5) / GRID, 1 - (i // GRID + 0.5) / GRID)
            for lp in f.loops:
                lp[uv].uv = c
            f.smooth = False
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(material(glow))
        ob = bpy.data.objects.new(name, me)
        coll.objects.link(ob)
        return ob


# ---------------------------------------------------------------- shared rod parts
ROD_LEN = 4.0     # grip end to tip, studs (no held-rod model in the project yet: recorded assumption)
GRIP_HALF = 0.42  # grip from y = +0.42 (butt) to y = -0.42 (fore end); origin = grip middle


def rod_curve(n=12, bend=0.6, jitter=0.0, seed=1):
    """Shaft centre line from the fore grip to the tip: along -Y, curving up (+Z)."""
    rnd = random.Random(seed)
    L = ROD_LEN - 2 * GRIP_HALF
    pts = []
    for i in range(n + 1):
        u = i / n
        p = Vector((0, -GRIP_HALF - L * u, bend * u * u))
        if jitter and 0 < i < n:
            p += Vector((rnd.uniform(-jitter, jitter), 0, rnd.uniform(-jitter, jitter) * 0.6))
        pts.append(p)
    return pts


def grip(m, keys, r=0.125, seg=8, ridges=6):
    """Grip along y in [-GRIP_HALF, GRIP_HALF] with alternating wrap bands + a butt cap."""
    ys = [GRIP_HALF - 2 * GRIP_HALF * k / ridges for k in range(ridges + 1)]
    pts = [(0, y, 0) for y in ys]
    rad = [r * (1.0 if k % 2 == 0 else 1.08) for k in range(ridges + 1)]
    m.sweep(pts, rad, seg, [keys[k % len(keys)] for k in range(ridges)], rot0=pi / seg)


def reel(m, body, rim, handle, y=-0.72, r=0.24, w=0.17, seg=10):
    """Side-mounted spool on the -X side of the fore grip, axis along X, with a crank."""
    x0 = -0.12
    m.box((x0 - 0.05, y, -0.02), (0.12, 0.08, 0.1), body)                      # bracket
    m.cyl((x0 - 0.1, y, 0), (x0 - 0.1 - w, y, 0), r, r, seg, body)             # spool
    m.cyl((x0 - 0.1 - w, y, 0), (x0 - 0.13 - w, y, 0), r * 1.08, r * 1.08, seg, rim)  # outer rim
    m.cyl((x0 - 0.07, y, 0), (x0 - 0.1, y, 0), r * 1.08, r * 1.08, seg, rim)   # inner rim
    hx = x0 - 0.13 - w
    m.box((hx - 0.035, y, r * 0.55), (0.06, 0.06, r * 1.1), handle)            # crank arm
    m.cyl((hx - 0.06, y, r * 1.05), (hx - 0.2, y, r * 1.05), 0.045, 0.045, 6, handle)  # knob
    return Vector((x0 - 0.1 - w / 2, y, 0))


def guides(m, curve, radii, key, at=(0.25, 0.5, 0.72, 0.9), R=0.075):
    """Small line guides under the shaft (post + ring)."""
    n = len(curve) - 1
    for u in at:
        i = min(n - 1, int(u * n))
        p = curve[i].lerp(curve[i + 1], u * n - i)
        r = radii[i]
        t = (curve[i + 1] - curve[i]).normalized()
        m.box(p + Vector((0, 0, -r - 0.04)), (0.03, 0.03, 0.09), key)
        m.ring(p + Vector((0, 0, -r - 0.09 - R * 0.6)), t, R * 0.75, 0.018, key, seg=8, seg2=4)


def taper(n, r0, r1):
    return [r0 + (r1 - r0) * (i / n) for i in range(n + 1)]


# ---------------------------------------------------------------- plants
def plant_carrot(m, g):
    ORANGE, ORANGE_D, ORANGE_L = 'ff7f14', 'e86a0c', 'ff9c3a'
    LEAF, LEAF_D, LEAF_L = '52b83c', '3b9a2d', '6fd24c'
    # root: faceted taper, leaning ~20 deg, tip angled sideways; lowest point on the ground
    lean = Matrix.Rotation(radians(-22), 3, 'Y')
    pts = [lean @ Vector(p) for p in ((0, 0, 1.40), (0.0, 0, 1.18), (0.0, 0, 0.90), (0.03, 0, 0.62), (0.08, 0, 0.36), (0.16, 0, 0.14), (0.24, 0, 0.02))]
    radii = [0.27, 0.30, 0.27, 0.21, 0.14, 0.07, 0.012]
    keys = [ORANGE_L, ORANGE, ORANGE_D, ORANGE, ORANGE_D, ORANGE]
    m.sweep(pts, radii, 7, keys, rot0=0.2)
    for i, (y, h) in enumerate(((0.95, 0.06), (0.62, 0.05))):  # shallow grooves (ring bands)
        c = lean @ Vector((0.02 + i * 0.03, 0, y))
        m.cyl(c - lean @ Vector((0, 0, h / 2)), c + lean @ Vector((0, 0, h / 2)), radii[2 + i] + 0.006, radii[2 + i] - 0.01, 7, ORANGE_D, 0.2)
    top = lean @ Vector((0, 0, 1.40))
    m.cyl(top - Vector((0, 0, 0.02)), top + Vector((0, 0, 0.10)), 0.13, 0.09, 7, LEAF_D)  # green crown
    for k, (ang, tilt, L, key) in enumerate(((90, 28, 1.05, LEAF), (215, 34, 0.95, LEAF_L), (330, 22, 0.88, LEAF))):
        d = Vector((cos(radians(ang)) * sin(radians(tilt)), sin(radians(ang)) * sin(radians(tilt)), cos(radians(tilt))))
        base = top + Vector((0, 0, 0.06))
        m.leaf(base, base + d * L * 1.1, 0.21, key, LEAF_D)


# ---------------------------------------------------------------- plant helpers
def basis(n):
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    return n, u, n.cross(u)


def prof_r(zr, z):
    """Radius of a (z, r) profile at height z (linear between samples)."""
    for (z0, r0), (z1, r1) in zip(zr, zr[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * (z - z0) / max(z1 - z0, 1e-6)
    return zr[-1][1]


def lathe(m, zr, keys, seg=9, rot0=0.0, x=0.0, y=0.0):
    m.sweep([(x, y, z) for z, _ in zr], [r for _, r in zr], seg, keys, rot0=rot0, up=(1, 0, 0))


def star4(g, p, n, size, key):
    """Four-point sparkle (two crossed diamonds) lying on a surface with normal n."""
    n, u, v = basis(n)
    g.leaf(p - u * size, p + u * size, size * 0.22, key, up=n, fold=0.2)
    g.leaf(p - v * size * 0.7, p + v * size * 0.7, size * 0.18, key, up=n, fold=0.2)


def plant_strawberry(m, g):
    R, R_D, R_L = 'e8283a', 'b81a2c', 'ff4d5a'
    SEED = 'ffe7a6'
    LEAF, LEAF_D = '4fb83a', '33882a'
    zr = [(0.02, 0.03), (0.16, 0.2), (0.4, 0.42), (0.7, 0.56), (0.98, 0.6), (1.18, 0.52), (1.3, 0.34), (1.34, 0.06)]
    lathe(m, zr, [R_D, R_D, R, R, R_L, R_L, R])
    for row, z in enumerate((0.3, 0.55, 0.8, 1.05)):  # raised pale seeds in staggered rows
        r = prof_r(zr, z)
        n = 6 if row == 0 else 8
        for k in range(n):
            a = 2 * pi * (k + 0.5 * (row % 2)) / n
            d = Vector((cos(a), sin(a), 0))
            m.ball(Vector((0, 0, z)) + d * (r + 0.004), 0.045, SEED, 0, (1, 1, 1.5))
    top = Vector((0, 0, 1.28))
    for layer, (n, L, tilt, key) in enumerate(((6, 0.66, -12, LEAF_D), (5, 0.5, 8, LEAF))):  # layered crown
        b = top + Vector((0, 0, 0.03 * layer))
        for k in range(n):
            a = 2 * pi * k / n + layer * 0.6
            d = Vector((cos(a) * cos(radians(tilt)), sin(a) * cos(radians(tilt)), sin(radians(tilt))))
            m.leaf(b, b + d * L, 0.17, key, LEAF_D)
    m.cyl(top, top + Vector((0.06, 0, 0.38)), 0.065, 0.04, 6, LEAF_D)


def plant_blueberry(m, g):
    B = ('5c66d6', '3d44b8', '2a2f86')
    CAL, CAL_L = '1b1d4e', '8a90e0'
    STEM, LEAF, LEAF_D = '6b8f3a', '4fb83a', '33882a'
    berries = (((-0.36, 0.0, 0.42), 0.42, (-0.45, -0.65, 0.6)),
               ((0.38, -0.04, 0.4), 0.4, (0.45, -0.65, 0.6)),
               ((0.0, 0.26, 0.98), 0.4, (0.0, -0.45, 0.9)))
    for c, r, face in berries:
        c = Vector(c)
        m.ball(c, r, B, 1, (1, 1, 0.94))
        n, u, v = basis(face)
        p = c + n * r * 0.93
        m.cyl(p - n * 0.05, p + n * 0.03, 0.11, 0.09, 5, CAL)               # calyx crown
        for k in range(5):                                                    # star points
            a = 2 * pi * k / 5
            d = u * cos(a) + v * sin(a)
            m.leaf(p + d * 0.05, p + d * 0.2 + n * 0.05, 0.05, CAL, CAL, up=n, fold=0.3)
        m.ball(c + Vector((-0.12, -0.2, 0.22)) * (r / 0.4), 0.06, CAL_L, 0)    # bloom highlight
    s0 = Vector((0.0, 0.3, 1.36))
    m.sweep([s0, s0 + Vector((0.05, 0.02, 0.22)), s0 + Vector((0.16, 0.05, 0.36))], [0.05, 0.04, 0.03], 5, STEM)
    tip = s0 + Vector((0.16, 0.05, 0.36))
    m.leaf(tip, tip + Vector((0.42, -0.12, 0.12)), 0.17, LEAF, LEAF_D)
    m.leaf(tip, tip + Vector((-0.3, -0.18, 0.2)), 0.14, LEAF, LEAF_D)


def plant_sunflower(m, g):
    Y, Y_D, Y_L = 'ffc81f', 'f0a30f', 'ffe066'
    DISC, DISC_D, DISC_L = '6b3a1c', '4a2612', '8a5530'
    G, G_D = '4fae36', '37862a'
    c = Vector((0, -0.16, 1.9))
    n, u, v = basis((0, -0.78, 0.55))
    back = c - n * 0.16
    m.sweep([(0, 0, 0), (0.02, 0.03, 0.6), (0.0, 0.04, 1.2), back + Vector((0, 0.02, -0.12))], [0.085, 0.08, 0.072, 0.066], 6, G_D, up=(1, 0, 0))
    for base, d in (((0.02, 0.03, 0.55), (0.55, -0.1, 0.25)), ((0.0, 0.04, 1.0), (-0.5, -0.12, 0.2))):
        b = Vector(base)
        m.leaf(b, b + Vector(d), 0.22, G, G_D)
    m.cyl(back, c, 0.4, 0.5, 12, G)                                           # green back
    m.cyl(c, c + n * 0.07, 0.47, 0.45, 12, DISC)                               # seed disc
    m.cyl(c + n * 0.07, c + n * 0.11, 0.28, 0.22, 10, DISC_D)                  # raised centre
    for k in range(10):                                                       # seed bumps
        a = 2 * pi * k / 10
        m.ball(c + n * 0.075 + (u * cos(a) + v * sin(a)) * 0.36, 0.045, DISC_L, 0)
    for layer, (L, key, key2, off) in enumerate(((0.98, Y_D, Y_D, 0.0), (0.88, Y, Y_L, pi / 12))):
        for k in range(12):
            a = 2 * pi * k / 12 + off
            d = u * cos(a) + v * sin(a)
            base = c + d * 0.36 + n * (0.0 + 0.04 * layer)
            m.leaf(base, c + d * L + n * (0.02 + 0.05 * layer), 0.15, key, key2, up=n, fold=0.25)


def plant_bamboo(m, g):
    G, G_L = '6cc43f', '84d655'
    NODE, NODE_D = 'c6e88a', '4f9e2d'
    TOP = 'e8f5c8'
    LEAF, LEAF_D = '5cc23e', '3f9a2c'
    for x, y, h, r, segs in ((0.0, 0.0, 2.35, 0.17, 5), (0.4, 0.12, 1.75, 0.15, 4), (-0.34, 0.2, 1.35, 0.14, 3)):
        step = h / segs
        for k in range(segs):
            z0, z1 = k * step, (k + 1) * step
            m.cyl((x, y, z0), (x, y, z1 - 0.02), r, r * 0.97, 8, G if k % 2 == 0 else G_L, pi / 8)
            if k > 0:                                                          # pale joint ring
                m.cyl((x, y, z0 - 0.035), (x, y, z0 + 0.035), r * 1.13, r * 1.13, 8, NODE, pi / 8)
        m.cyl((x, y, h - 0.02), (x, y, h + 0.03), r * 1.1, r * 1.05, 8, NODE_D, pi / 8)   # cut rim
        m.cyl((x, y, h + 0.03), (x, y, h + 0.035), r * 0.85, r * 0.85, 8, TOP, pi / 8)    # pale cut face
        z = h - step                                                           # leaves at the upper joint
        sx = 1 if x >= 0 else -1
        m.sweep([(x, y, z), (x + 0.18 * sx, y - 0.04, z + 0.12)], [0.025, 0.02], 4, NODE_D)
        tip = Vector((x + 0.18 * sx, y - 0.04, z + 0.12))
        m.leaf(tip, tip + Vector((0.5 * sx, -0.2, 0.05)), 0.12, LEAF, LEAF_D)
        m.leaf(tip, tip + Vector((0.3 * sx, -0.35, 0.28)), 0.11, LEAF, LEAF_D)


def plant_golden_apple(m, g):
    GOLD, GOLD_D, GOLD_L, GOLD_DD = 'ffc21a', 'e6a10e', 'ffd95a', 'c47f08'
    STEM, LEAF, LEAF_D, STAR = '6b4423', '5cc23e', '3f9a2c', 'fff6c8'
    zr = [(0.04, 0.06), (0.08, 0.3), (0.26, 0.55), (0.55, 0.64), (0.82, 0.6), (1.0, 0.46), (1.08, 0.24), (1.02, 0.08)]
    lathe(m, zr, [GOLD_DD, GOLD_D, GOLD, GOLD, GOLD_L, GOLD_L, GOLD_D], seg=10)
    m.cyl((0, 0, 0.96), (0.07, 0, 1.4), 0.05, 0.035, 5, STEM)
    m.leaf(Vector((0.05, 0, 1.28)), Vector((0.55, -0.12, 1.48)), 0.18, LEAF, LEAF_D)
    d = Vector((-0.5, -0.72, 0.45)).normalized()
    star4(g, Vector((0, 0, 0.66)) + d * 0.64, d, 0.2, STAR)                   # star highlight


def plant_frostberry(m, g):
    BLUE = ('8fd0ff', '5aa8e8', '3f86c8')
    SNOW, SNOW_D = 'ffffff', 'dcecff'
    TWIG, TWIG_D = '6b7f99', '4f5f75'
    ICE, ICE_L = '5fe0ff', 'a8f4ff'
    m.sweep([(0, 0.05, 0), (0, 0.05, 0.5), (0.05, 0.08, 1.0), (0.0, 0.1, 1.35)], [0.07, 0.065, 0.05, 0.035], 5, TWIG_D, up=(1, 0, 0))
    berries = (((-0.34, -0.1, 0.36), 0.34), ((0.32, -0.12, 0.34), 0.32), ((0.0, -0.3, 0.3), 0.3),
               ((-0.16, 0.08, 0.86), 0.32), ((0.24, 0.02, 0.9), 0.3))
    for c, r in berries:
        c = Vector(c)
        m.sweep([c + Vector((0, 0.1, r)), Vector((0, 0.08, c.z + r + 0.2))], [0.02, 0.025], 4, TWIG)
        m.ball(c, r, BLUE, 1)
        m.ball(c + Vector((0, 0, r * 0.78)), r * 0.58, (SNOW, SNOW, SNOW_D), 1, (1, 1, 0.38))  # snow cap
    for base, tip, rad in (((0.05, 0.1, 1.1), (0.45, -0.1, 1.75), 0.09),         # ice crystals
                           ((0.0, 0.1, 1.2), (-0.2, 0.0, 1.95), 0.1),
                           ((-0.05, 0.1, 1.05), (-0.55, -0.05, 1.55), 0.08)):
        g.prism(base, tip, rad, ICE, 4)
    g.prism((0.02, 0.08, 1.25), (0.1, -0.05, 1.62), 0.05, ICE_L, 4)


def plant_coral_bloom(m, g):
    ROCK = ('9aa3b5', '7d869a', '5f6779')
    C, C_D, C_L = 'ff8a73', 'e86f5a', 'ffb09c'
    FOAM, FOAM_D = '7fe3c4', '4fc4a0'
    STAM, STAM_D = 'ffd83a', 'e8a91a'
    m.ball((0, 0, 0.16), 0.5, ROCK, 1, (1.25, 1.0, 0.45))
    trunk = [(0, 0, 0.2), (0.02, 0, 0.55), (0, 0.02, 0.9)]
    m.sweep(trunk, [0.15, 0.13, 0.11], 6, C_D)
    branches = [((0, 0.02, 0.9), (-0.32, 0.0, 1.25), (-0.5, -0.04, 1.55)),
                ((0, 0.02, 0.9), (0.3, -0.02, 1.2), (0.52, -0.06, 1.42)),
                ((-0.32, 0.0, 1.25), (-0.18, 0.08, 1.6), (-0.22, 0.1, 1.82)),
                ((0.3, -0.02, 1.2), (0.38, 0.06, 1.55), (0.36, 0.06, 1.78))]
    for b in branches:
        m.sweep(list(b), [0.1, 0.08, 0.055], 6, [C, C_L])
        m.ball(b[-1], 0.07, C_L, 0)
    stem_top = Vector((0.02, 0.0, 1.62))
    m.sweep([Vector((0, 0.02, 0.9)), Vector((0.03, 0.0, 1.3)), stem_top], [0.09, 0.075, 0.06], 6, C)
    f = stem_top + Vector((0, 0, 0.06))
    n, u, v = basis((0, -0.35, 1))
    for k in range(6):                                                        # seafoam flower
        a = 2 * pi * k / 6
        d = u * cos(a) + v * sin(a)
        m.leaf(f, f + d * 0.42 + n * 0.12, 0.15, FOAM, FOAM_D, up=n, fold=0.3)
    m.cyl(f, f + n * 0.06, 0.1, 0.08, 6, STAM_D)
    for k in range(5):                                                        # yellow stamens
        a = 2 * pi * k / 5 + 0.3
        tip = f + n * 0.3 + (u * cos(a) + v * sin(a)) * 0.1
        m.cyl(f + n * 0.05, tip, 0.018, 0.014, 4, STAM_D)
        m.ball(tip, 0.04, STAM, 0)


def plant_ember_pepper(m, g):
    R, R_D, R_L = 'd6162b', 'a80f22', 'f03a3f'
    G, G_D = '4f9e2d', '2f6e1c'
    EMBER, EMBER_L = 'ff7a1a', 'ffc24a'
    body = [Vector(p) for p in ((0, 0, 1.72), (0.02, 0, 1.55), (0.0, 0, 1.2), (-0.06, 0, 0.82), (0.0, 0, 0.44), (0.16, 0, 0.17), (0.36, 0, 0.06), (0.5, 0, 0.12))]
    rad = [0.2, 0.32, 0.34, 0.31, 0.25, 0.16, 0.08, 0.02]
    m.sweep(body, rad, 8, [R_L, R, R, R_D, R, R_D, R_D], rot0=0.2, up=(0, -1, 0))
    m.cyl((0, 0, 1.66), (0, 0, 1.84), 0.25, 0.13, 6, G_D)                      # calyx cap
    for k in range(5):
        a = 2 * pi * k / 5
        d = Vector((cos(a), sin(a), 0))
        m.leaf(Vector((0, 0, 1.72)) + d * 0.12, Vector((0, 0, 1.6)) + d * 0.36, 0.08, G, G_D)
    m.sweep([(0, 0, 1.82), (0, 0, 2.05), (0.12, 0, 2.2), (0.26, 0, 2.14)], [0.06, 0.055, 0.045, 0.035], 5, G)  # hooked stem
    pts = []                                                                   # glowing fissure (front)
    for i in range(1, 6):
        p = body[i]
        pts.append(p + Vector((0.06 * (1 if i % 2 else -1), -rad[i] * 0.97, 0)))
    g.sweep(pts, [0.03, 0.045, 0.05, 0.04, 0.02], 4, EMBER, rot0=pi / 4)
    g.ball(pts[2] + Vector((0, -0.03, 0)), 0.05, EMBER_L, 0)


def plant_ancient_fern(m, g):
    SOIL = ('8a6440', '6b4a2e', '503620')
    F, F_D, F_L, SPIRAL = '4f8f3a', '3a6e2b', '7bbf4e', 'a3c75a'
    m.ball((0, 0, 0.05), 0.45, SOIL, 1, (1.2, 1.1, 0.35))
    for ang, lift in ((200, 1.15), (330, 1.0), (80, 0.9)):                     # arching fronds
        d = Vector((cos(radians(ang)), sin(radians(ang)), 0))
        pts = [Vector((0, 0, 0.12)) + d * 0.05, d * 0.35 + Vector((0, 0, 0.8 * lift)), d * 0.75 + Vector((0, 0, 1.0 * lift)), d * 1.05 + Vector((0, 0, 0.8 * lift))]
        m.sweep(pts, [0.05, 0.04, 0.03, 0.015], 5, F_D)
        side = d.cross(Vector((0, 0, 1))).normalized()
        for k in range(1, 7):                                                 # leaflet pairs
            t = k / 7
            i = min(2, int(t * 3))
            p = pts[i].lerp(pts[i + 1], t * 3 - i)
            L = 0.26 * (1 - t * 0.6)
            for s in (1, -1):
                m.leaf(p, p + side * s * L + Vector((0, 0, 0.06)) + d * 0.08, 0.07, F if k % 2 else F_L, F_D)
    stem = [Vector((0, 0, 0.12)), Vector((0.02, -0.02, 0.8)), Vector((0.0, -0.04, 1.45))]
    m.sweep(stem, [0.07, 0.065, 0.06], 6, F_D)
    c = Vector((0.0, -0.04, 1.72))                                            # fiddlehead spiral (side plane)
    spiral = []
    for k in range(26):
        t = k / 25
        a = -pi / 2 + t * 2 * pi * 1.6
        r = 0.27 * (1 - t * 0.85)
        spiral.append(c + Vector((0, -r * cos(a), r * sin(a))))
    spiral[0] = stem[-1] + (spiral[0] - stem[-1]) * 1.0
    m.sweep([stem[-1]] + spiral, [0.06] + [0.065 * (1 - k / 26 * 0.6) for k in range(26)], 6, SPIRAL)


def plant_moonflower(m, g):
    W, W_D, W_DD = 'f4f6fb', 'd8dde8', 'b9c2d6'
    THROAT = '9c8ae0'
    G, G_D = '4f9e5a', '336e3d'
    GOLD = 'ffd24a'
    base = Vector((0, 0.12, 1.05))
    n = Vector((-0.8, -0.15, 0.58)).normalized()
    m.sweep([(0, 0, 0), (0.02, 0.06, 0.55), base], [0.07, 0.065, 0.06], 6, G_D, up=(1, 0, 0))
    m.leaf(Vector((0.02, 0.05, 0.4)), Vector((0.55, -0.05, 0.62)), 0.2, G, G_D)
    m.leaf(Vector((0.02, 0.06, 0.65)), Vector((-0.5, -0.1, 0.85)), 0.18, G, G_D)
    lens = [0, 0.18, 0.36, 0.54, 0.7, 0.8]
    radii = [0.06, 0.08, 0.12, 0.2, 0.36, 0.5]
    m.sweep([base + n * l for l in lens], radii, 10, [W_DD, W_D, W_D, W, W], up=(1, 0, 0))   # trumpet
    mouth = base + n * 0.78
    m.cyl(mouth - n * 0.1, mouth, 0.3, 0.47, 10, THROAT)                       # throat
    _, u, v = basis(n)
    for k in range(5):                                                        # pointed petal tips
        a = 2 * pi * k / 5 + 0.3
        d = u * cos(a) + v * sin(a)
        m.leaf(mouth + d * 0.42, mouth + d * 0.72 + n * 0.08, 0.13, W, W_D, up=n, fold=0.25)
    cc = Vector((0.35, 0.0, 2.0))                                             # gold crescent
    arc = [cc + Vector((cos(a), 0, sin(a))) * 0.24 for a in [radians(x) for x in range(50, 320, 30)]]
    g.sweep(arc, [0.012, 0.03, 0.05, 0.065, 0.07, 0.065, 0.05, 0.03, 0.012][:len(arc)], 5, GOLD, up=(0, 1, 0))


def plant_crystal_lotus(m, g):
    PAD, PAD_L = '1f5a63', '2a7680'
    CR, CR_D, CR_L = '4fe8ff', '2fbfe0', '9ff6ff'
    CORE = 'd8fbff'
    m.cyl((0, 0, 0), (0, 0, 0.12), 0.95, 0.9, 12, PAD)
    m.cyl((0, 0, 0.12), (0, 0, 0.16), 0.86, 0.8, 12, PAD_L)
    for ring, (n, r0, tilt, L, rad, off) in enumerate(((8, 0.42, 55, 0.85, 0.15, 0.0), (6, 0.2, 28, 0.9, 0.14, pi / 6))):
        for k in range(n):
            a = 2 * pi * k / n + off
            d = Vector((cos(a), sin(a), 0))
            b = Vector((0, 0, 0.14)) + d * r0
            tip = b + (d * sin(radians(tilt)) + Vector((0, 0, cos(radians(tilt))))) * L
            m.prism(b, tip, rad, (CR, CR_D, CR_L)[(k + ring) % 3], 4, a)
    g.prism((0, 0, 0.14), (0, 0, 0.95), 0.11, CORE, 6)


def plant_starfruit(m, g):
    Y, Y_D, Y_L = 'ffd83a', 'f2b91e', 'fff09a'
    PALE, SEED, STEM = 'fff3b0', '8a5a2c', '6b4423'
    star = [1.0 if k % 2 == 0 else 0.58 for k in range(10)]
    axis = [(-0.85, 0.05, 0.48), (-0.7, 0.05, 0.5), (-0.4, 0.05, 0.5), (0.0, 0.05, 0.5), (0.4, 0.05, 0.5), (0.7, 0.05, 0.5), (0.85, 0.05, 0.48)]
    m.sweep(axis, [0.08, 0.32, 0.46, 0.5, 0.46, 0.32, 0.08], 10, [Y_D, Y, Y_L, Y, Y_D, Y_D], rot0=pi / 2, up=(0, 0, 1), shape=star)
    m.cyl((0.85, 0.05, 0.48), (1.0, 0.05, 0.52), 0.05, 0.035, 5, STEM)
    c = Vector((0.1, -0.72, 0.46))                                            # cut slice, facing front
    n = Vector((0.15, -1, 0.25)).normalized()
    m.sweep([c - n * 0.06, c + n * 0.06], [0.44, 0.44], 10, PALE, rot0=pi / 2, up=(0, 0, 1), shape=star)
    _, u, v = basis(n)
    for k in range(5):
        a = 2 * pi * k / 5 + pi / 2
        m.ball(c + n * 0.06 + (u * cos(a) + v * sin(a)) * 0.13, 0.035, SEED, 0, (1, 1, 1))
    m.loop([c + n * 0.065 + (u * cos(2 * pi * k / 10 + pi / 2) + v * sin(2 * pi * k / 10 + pi / 2)) * 0.42 * star[k] for k in range(10)], n, 0.02, 4, Y_D)


def plant_nebula_orchid(m, g):
    V, V_D, V_L = '8a4dff', '6a2fd6', 'b48cff'
    LIP, CENTRE = 'ff5fc0', 'ff9ad8'
    G, G_D = '4f9e5a', '336e3d'
    SPECK = 'f4dcff'
    m.leaf(Vector((0, 0, 0.05)), Vector((0.62, -0.25, 0.35)), 0.26, G, G_D)
    m.leaf(Vector((0, 0, 0.05)), Vector((-0.6, -0.05, 0.3)), 0.24, G, G_D)
    stem = [Vector(p) for p in ((0, 0, 0), (0.0, 0.05, 0.7), (0.08, 0.04, 1.3), (0.28, -0.1, 1.6))]
    m.sweep(stem, [0.05, 0.045, 0.04, 0.035], 5, G_D, up=(1, 0, 0))
    f = Vector((0.32, -0.2, 1.62))
    n, u, v = basis((0.25, -0.9, 0.25))
    v = Vector((0, 0, 1)) - n * n.z
    v.normalize()
    u = v.cross(n)
    def petal(ang, L, w, key, key2):
        d = u * cos(radians(ang)) + v * sin(radians(ang))
        tip = f + d * L + n * 0.08
        m.leaf(f + d * 0.04, tip, w, key, key2, up=n, fold=0.3)
        for t in (0.45, 0.65):                                               # luminous speckles
            g.ball(f.lerp(tip, t) + n * 0.045 + d.cross(n) * 0.03, 0.022, SPECK, 0)
    for ang in (90, 210, 330):
        petal(ang, 0.58, 0.16, V, V_D)                                        # sepals
    for ang in (30, 150):
        petal(ang, 0.48, 0.2, V_L, V)                                         # petals
    m.leaf(f, f - v * 0.42 + n * 0.12, 0.18, LIP, V_D, up=n, fold=0.45)        # lip
    m.ball(f + n * 0.06, 0.09, CENTRE, 1)
    b0 = stem[2]                                                              # bud on a side stem
    b1 = Vector((-0.28, -0.05, 1.5))
    m.sweep([b0, b0.lerp(b1, 0.5) + Vector((0, 0, 0.08)), b1], [0.03, 0.025, 0.02], 4, G_D)
    m.ball(b1 + Vector((-0.03, 0, 0.1)), 0.11, (V_L, V, V_D), 1, (1, 1, 1.45))


def plant_world_tree(m, g):
    ROCK = ('8a8e99', '6f737e', '555963')
    BARK, BARK_D = '7a5232', '5e3e24'
    LEAF = (('6fd25a', '4fbf4a', '2f8f3c'), ('7ad866', '5fcf5a', '3fae4a'), ('8ce274', '6fd862', '4fbf4a'))
    TURQ = '2ff0dc'
    m.ball((0, 0, 0.22), 0.62, ROCK, 1, (1.3, 1.1, 0.55))
    for k in range(5):                                                        # roots over the rock
        a = 2 * pi * k / 5 + 0.4
        d = Vector((cos(a), sin(a), 0))
        pts = [Vector((0, 0, 0.5)) + d * 0.1, d * 0.42 + Vector((0, 0, 0.46)), d * 0.75 + Vector((0, 0, 0.28)), d * 0.98 + Vector((0, 0, 0.03))]
        m.sweep(pts, [0.13, 0.1, 0.07, 0.035], 5, BARK_D)
        g.sweep([p + Vector((0, 0, r * 0.9)) for p, r in zip(pts[:3], (0.13, 0.1, 0.07))], [0.022, 0.02, 0.016], 4, TURQ)
    trunk = [Vector((0, 0, 0.35)), Vector((0.03, 0, 0.9)), Vector((-0.02, 0.02, 1.4)), Vector((0, 0, 1.75))]
    tr = [0.24, 0.2, 0.17, 0.15]
    m.sweep(trunk, tr, 7, [BARK, BARK_D, BARK], rot0=0.2, up=(1, 0, 0))
    for k in range(3):                                                        # glowing seams up the trunk
        a = 2 * pi * k / 3 + 0.5
        seam = []
        for i, (p, r) in enumerate(zip(trunk, tr)):
            aa = a + i * 0.35
            seam.append(p + Vector((cos(aa), sin(aa), 0)) * r * 0.97)
        g.sweep(seam, [0.025] * len(seam), 4, TURQ)
    for c, r, sc, key in (((0, 0, 1.6), 0.82, (1, 1, 0.55), LEAF[0]), ((0.02, -0.02, 2.06), 0.64, (1, 1, 0.6), LEAF[1]), ((0, 0, 2.44), 0.42, (1, 1, 0.75), LEAF[2])):
        m.ball(c, r, key, 1, sc)                                              # tiered canopy


# ---------------------------------------------------------------- rods
def rod_twig_caster(m, g):
    BARK, BARK_D, BARK_L = '8a5530', '6b3e20', 'a46a3e'
    CORD, CORD_D = 'dcbd8c', 'c19f6c'
    WOOD, WOOD_D = 'c58c48', '8a5a2c'
    LEAF, LEAF_D = '5cc23e', '3f9a2c'
    grip(m, [CORD, CORD_D])
    m.cyl((0, GRIP_HALF + 0.1, 0), (0, GRIP_HALF, 0), 0.1, 0.14, 7, BARK_D)         # knot at the butt
    curve = rod_curve(n=10, bend=0.7, jitter=0.05, seed=7)
    radii = taper(len(curve) - 1, 0.11, 0.035)
    m.sweep(curve, radii, 6, [BARK, BARK_D, BARK, BARK_L, BARK, BARK_D, BARK, BARK_L, BARK, BARK_D], rot0=0.3)
    for i in (3, 6):  # bark knots
        m.ball(curve[i] + Vector((0.0, 0, radii[i] * 0.6)), radii[i] * 0.7, BARK_D, 0, (1, 1.3, 0.8))
    # branch fork with a leaf, two more leaves along the twig, one near the tip
    f0 = curve[4]
    f1 = f0 + Vector((0.40, -0.26, 0.40))
    m.sweep([f0, f0.lerp(f1, 0.5) + Vector((0, 0, 0.05)), f1], [0.06, 0.045, 0.022], 5, BARK, rot0=0.2)
    m.leaf(f1, f1 + Vector((0.30, -0.30, 0.16)), 0.14, LEAF, LEAF_D)
    m.leaf(f0, f0 + Vector((-0.12, -0.32, 0.30)), 0.12, LEAF, LEAF_D)
    m.leaf(curve[2], curve[2] + Vector((-0.34, -0.12, 0.22)), 0.12, LEAF, LEAF_D)
    m.leaf(curve[8], curve[8] + Vector((0.26, -0.18, 0.2)), 0.1, LEAF, LEAF_D)
    m.ball(curve[-1], 0.045, BARK_D, 0)                                               # tip nub
    reel(m, WOOD, WOOD_D, BARK_D)
    guides(m, curve, radii, CORD_D, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_infinity(m, g):
    GRAPH, GRAPH_D, GRAPH_L = '30353e', '1f2329', '454c57'
    TURQ, TURQ_L = '2ff0dc', 'a8fff5'
    grip(m, [GRAPH_D, '15181c'], r=0.13, ridges=8)
    m.cyl((0, GRIP_HALF + 0.09, 0), (0, GRIP_HALF, 0), 0.09, 0.15, 6, GRAPH)         # butt cap
    curve = rod_curve(n=12, bend=0.55)
    radii = taper(len(curve) - 1, 0.115, 0.04)
    m.sweep(curve, radii, 6, [GRAPH, GRAPH_D] * 6, rot0=pi / 6)
    for i in (2, 5, 8):  # angular collars
        m.cyl(curve[i] + Vector((0, 0.03, 0)), curve[i] - Vector((0, 0.03, 0)), radii[i] * 1.35, radii[i] * 1.35, 6, GRAPH_L, pi / 6)
    # turquoise energy channel along the top of the shaft (glow mesh)
    top = [p + Vector((0, 0, r * 0.98)) for p, r in zip(curve, radii)]
    g.sweep(top[:-1], [0.028] * (len(top) - 1), 4, TURQ, rot0=pi / 4)
    g.ball(curve[-1] + Vector((0, -0.04, 0.01)), 0.065, TURQ_L, 1)                   # glowing tip
    hub = reel(m, GRAPH, GRAPH_L, GRAPH_D, r=0.2)
    # sideways figure-eight (lemniscate) around the spool, in the side (Y-Z) plane, two open loops
    a = 0.55
    pts = []
    for k in range(36):
        t = 2 * pi * k / 36
        s = 1 + sin(t) ** 2
        pts.append(hub + Vector((-0.02, a * cos(t) / s, a * sin(t) * cos(t) / s)))
    g.loop(pts, (1, 0, 0), 0.045, 6, TURQ)
    guides(m, curve, radii, GRAPH_L, at=(0.28, 0.55, 0.8))
    for u in (0.28, 0.55, 0.8):  # small glowing dots on the guides
        i = int(u * (len(curve) - 1))
        g.ball(curve[i] + Vector((0, 0, -radii[i] - 0.22)), 0.028, TURQ, 0)
    return late_infinity(m, g, curve, radii)


# ---------------------------------------------------------------- more rod helpers
XAX = Vector((1, 0, 0))


def frame(curve, i):
    """Tangent and 'up' (in the bend plane) at curve point i. Side = X."""
    t = (curve[min(i + 1, len(curve) - 1)] - curve[max(i - 1, 0)]).normalized()
    return t, t.cross(XAX).normalized()


def collar(m, curve, radii, i, scale, key, h=0.035, seg=7, rot=0.0):
    t, _ = frame(curve, i)
    m.cyl(curve[i] - t * h, curve[i] + t * h, radii[i] * scale, radii[i] * scale, seg, key, rot)


def sample(curve, radii, u):
    n = len(curve) - 1
    i = min(n - 1, int(u * n))
    f = u * n - i
    return curve[i].lerp(curve[i + 1], f), radii[i] + (radii[i + 1] - radii[i]) * f, i


def helix(curve, radii, turns, off=0.02, phase=0.0, u0=0.02, u1=0.92, steps=48):
    pts = []
    for k in range(steps + 1):
        u = u0 + (u1 - u0) * k / steps
        p, r, i = sample(curve, radii, u)
        _, up = frame(curve, i)
        a = phase + u * turns * 2 * pi
        pts.append(p + (up * cos(a) + XAX * sin(a)) * (r + off))
    return pts


def side_line(curve, radii, sx, sz, frac=0.96, u0=0.0, u1=1.0, steps=20):
    pts = []
    for k in range(steps + 1):
        p, r, i = sample(curve, radii, u0 + (u1 - u0) * k / steps)
        _, up = frame(curve, i)
        pts.append(p + (XAX * sx + up * sz).normalized() * r * frac)
    return pts


def butt(m, key, r0=0.1, r1=0.145, seg=7):
    m.cyl((0, GRIP_HALF + 0.09, 0), (0, GRIP_HALF, 0), r0, r1, seg, key)


def rod_bamboo(m, g):
    G, G_L, G_D = '6cc43f', '84d655', '4f9e2d'
    JOINT = 'd8eea8'
    GRIP, GRIP_D = '3a2a1e', '2a1e14'
    REEL, REEL_D = '4fae36', '37862a'
    grip(m, [GRIP, GRIP_D])
    butt(m, G_D)
    curve = rod_curve(n=10, bend=0.6)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 8, [G, G_L] * 5, rot0=pi / 8)
    for i in (2, 4, 6, 8):
        collar(m, curve, radii, i, 1.25, JOINT, seg=8, rot=pi / 8)
    m.leaf(curve[6], curve[6] + Vector((0.3, -0.25, 0.2)), 0.1, G_L, G_D)
    m.ball(curve[-1], 0.05, JOINT, 0)
    reel(m, REEL, REEL_D, GRIP_D)
    guides(m, curve, radii, JOINT, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_vine_caster(m, g):
    W, W_D, W_L = 'b07a44', '8f5f32', 'c8955a'
    VINE, LEAF, LEAF_D = '3f9a2c', '5cc23e', '3f9a2c'
    CORD, CORD_D = 'e0c79a', 'c4a674'
    grip(m, [CORD, CORD_D])
    butt(m, W_D)
    curve = rod_curve(n=10, bend=0.65)
    radii = taper(10, 0.11, 0.04)
    m.sweep(curve, radii, 7, [W, W_L, W, W_D] * 3, rot0=0.2)
    vine = helix(curve, radii, 3.2, off=0.015)
    m.sweep(vine, [0.03] * len(vine), 4, VINE)
    for k in range(4, len(vine) - 2, 7):                                      # leaves off the vine
        p = vine[k]
        _, up = frame(curve, min(len(curve) - 2, int(k / len(vine) * 10)))
        out = (p - sample(curve, radii, 0.02 + 0.9 * k / 48)[0]).normalized()
        m.leaf(p, p + out * 0.26 + up * 0.08 + Vector((0, -0.08, 0)), 0.1, LEAF, LEAF_D)
    m.ball(curve[-1], 0.045, W_D, 0)
    reel(m, W_L, W_D, VINE)
    guides(m, curve, radii, W_D, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_woodland(m, g):
    B, B_D, B_L = '4a3322', '33231a', '5e4230'
    MOSS, MOSS_D = '6fae3a', '4f8f2a'
    AMBER, AMBER_RIM = 'ffb02e', '8a5a2c'
    WOOD, WOOD_D = 'a8743f', '7a5230'
    grip(m, [B_D, '6b4a2e'])
    butt(m, B_D)
    curve = rod_curve(n=10, bend=0.6, jitter=0.03, seed=3)
    radii = taper(10, 0.12, 0.042)
    split = [1.0, 0.84] * 4                                                  # split-bark grooves
    m.sweep(curve, radii, 8, [B, B_L, B, B_D] * 3, rot0=0.1, shape=split)
    for u in (0.15, 0.42, 0.7):                                              # moss patches on top
        p, r, i = sample(curve, radii, u)
        _, up = frame(curve, i)
        m.ball(p + up * r * 0.75, r * 0.85, (MOSS, MOSS, MOSS_D), 1, (1.1, 1.6, 0.55))
    p, r, i = sample(curve, radii, 0.3)                                      # amber knot (glow) on the side
    m.ring(p - XAX * r * 0.9, XAX, r * 0.65, 0.025, AMBER_RIM, seg=8, seg2=4)
    g.ball(p - XAX * r * 0.92, r * 0.55, AMBER, 1, (0.6, 1, 1))
    m.ball(curve[-1], 0.05, B_D, 0)
    reel(m, WOOD, WOOD_D, B_D)
    guides(m, curve, radii, WOOD_D, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_iron_caster(m, g):
    GUN, GUN_D, GUN_L = '4a4f58', '3a3e45', '5f6570'
    SIL, SIL_D = 'd8dde4', 'b5bcc6'
    RUB, RUB_D = '24272c', '33373d'
    grip(m, [RUB, RUB_D], ridges=8)
    butt(m, SIL_D, seg=6)
    curve = rod_curve(n=10, bend=0.5)
    radii = taper(10, 0.115, 0.042)
    m.sweep(curve, radii, 6, [GUN, GUN_D, GUN, GUN_L] * 3, rot0=pi / 6)
    for i in (2, 5, 8):                                                      # silver brackets + rivets
        collar(m, curve, radii, i, 1.45, SIL, h=0.05, seg=6, rot=pi / 6)
        _, up = frame(curve, i)
        for s in (1, -1):
            m.ball(curve[i] + XAX * s * radii[i] * 1.45, 0.025, SIL_D, 0)
        m.ball(curve[i] + up * radii[i] * 1.45, 0.025, SIL_D, 0)
    m.cyl(curve[-2], curve[-1], 0.05, 0.035, 6, SIL)
    reel(m, SIL, GUN_L, GUN_D, seg=8)
    guides(m, curve, radii, SIL, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_golden(m, g):
    GOLD, GOLD_D, GOLD_L = 'ffc21a', 'e6a10e', 'ffd95a'
    GRIP, GRIP_D = '2a2420', '1a1612'
    SHINE = 'fff3b0'
    grip(m, [GRIP, GRIP_D])
    butt(m, GOLD_D)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.11, 0.04)
    m.sweep(curve, radii, 8, [GOLD_D, GOLD] * 5, rot0=pi / 8)
    for i in (1, 3, 5, 7, 9):
        collar(m, curve, radii, i, 1.3, GOLD_L, seg=8, rot=pi / 8)
    m.cyl((0, -GRIP_HALF - 0.01, 0), (0, -GRIP_HALF - 0.08, 0), 0.15, 0.12, 8, GOLD_L)   # fore ferrule
    g.ball(curve[-1], 0.06, SHINE, 1)
    reel(m, GOLD, GOLD_L, GRIP_D)
    guides(m, curve, radii, GOLD_L, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_frost(m, g):
    ICE, ICE_D, ICE_L = '8fd0ff', '5aa8e8', 'c8ecff'
    NAVY, NAVY_D = '2c3e5c', '1f2c44'
    CICLE, FROST = 'c8f4ff', 'ffffff'
    TIP = 'a8f4ff'
    grip(m, [NAVY, NAVY_D])
    butt(m, ICE_D, seg=6)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 6, [ICE, ICE_L, ICE, ICE_D] * 3, rot0=pi / 6)
    for i in (2, 4, 6, 8):                                                   # backward icicles under the shaft
        t, up = frame(curve, i)
        base = curve[i] - up * radii[i] * 0.8
        m.prism(base, base - t * 0.28 - up * 0.2, radii[i] * 0.6, CICLE, 4)
    for i in (3, 7):                                                         # frost rings
        collar(m, curve, radii, i, 1.2, FROST, seg=6, rot=pi / 6)
    g.prism(curve[-2], curve[-1] + (curve[-1] - curve[-2]) * 0.6, 0.06, TIP, 4)
    reel(m, ICE_L, FROST, NAVY, seg=6)
    guides(m, curve, radii, FROST, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_crystal_caster(m, g):
    V, V_D, V_L = '7a3fd1', '5c2aa8', '9a66e8'
    AM, AM_L = 'c08cff', 'dcb8ff'
    GRIP, GRIP_D = '2a1c40', '3a2858'
    TIP = 'e2c8ff'
    grip(m, [GRIP, GRIP_D])
    butt(m, V_D, seg=6)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 6, [V, V_L, V, V_D] * 3, rot0=pi / 6)
    for k in range(1, 10):                                                   # amethyst prism ridge
        t, up = frame(curve, k)
        base = curve[k] + up * radii[k] * 0.7
        m.prism(base, base + up * (0.2 - k * 0.01) + t * 0.05, radii[k] * 0.55, AM if k % 2 else AM_L, 4, pi / 4)
    g.prism(curve[-2], curve[-1] + (curve[-1] - curve[-2]) * 0.7, 0.06, TIP, 4)
    reel(m, V_L, AM, GRIP, seg=6)                                            # faceted reel
    guides(m, curve, radii, AM_L, at=(0.3, 0.6, 0.85))
    return curve[-1]


def rod_magma(m, g):
    C, C_D, C_L = '2b2b2e', '1c1c1f', '45454a'
    LAVA, LAVA_L = 'ff6a1a', 'ffb03a'
    grip(m, [C_D, '3a2420'])
    butt(m, C_L, seg=6)
    curve = rod_curve(n=10, bend=0.5)
    radii = taper(10, 0.12, 0.045)
    m.sweep(curve, radii, 6, C, rot0=pi / 6)
    for i in (1, 3, 5, 7, 9):                                                # charcoal plates
        collar(m, curve, radii, i, 1.3, C_L, h=0.07, seg=6, rot=pi / 6)
    for sx in (1, -1):                                                       # molten seams
        line = side_line(curve, radii, sx, 0.35, frac=0.98, u0=0.02, u1=0.95)
        g.sweep(line, [0.022] * len(line), 4, LAVA)
    g.ball(curve[-1], 0.06, LAVA_L, 1)
    reel(m, C, C_L, C_D)
    y = -0.72                                                                # ember reel core
    g.cyl((-0.42, y, 0), (-0.445, y, 0), 0.16, 0.14, 8, LAVA)
    g.ball((-0.45, y, 0), 0.07, LAVA_L, 1, (0.5, 1, 1))
    guides(m, curve, radii, C_L, at=(0.3, 0.6, 0.85))
    return late_magma(m, g, curve, radii)


def rod_dragon(m, g):
    R, R_D, R_L = 'c81e2c', '9a1220', 'e8424a'
    FIN, FIN_D = 'ff8a3a', 'e86a1a'
    HORN, EYE, TOOTH = 'f3e3b3', 'ffd83a', 'fff6e0'
    GRIP, GRIP_D = '3a1418', '24090c'
    grip(m, [GRIP, GRIP_D])
    butt(m, R_D, seg=6)
    curve = rod_curve(n=10, bend=0.6)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 7, [R, R_D] * 5, rot0=0.2)
    for k in range(1, 10):                                                   # overlapping scales on top
        t, up = frame(curve, k)
        rot = Matrix.Identity(4)
        rot = (t.to_track_quat('-Y', 'Z')).to_matrix().to_4x4()
        m.box(curve[k] + up * radii[k] * 0.85, (radii[k] * 1.4, 0.12, 0.04), R_L, rot @ Matrix.Rotation(radians(18), 4, 'X'))
    for i, L in ((3, 0.3), (6, 0.24)):                                       # fins
        t, up = frame(curve, i)
        m.leaf(curve[i] + up * radii[i], curve[i] + up * (radii[i] + L) - t * 0.18, 0.1, FIN, FIN_D, up=XAX, fold=0.2)
    m.ball(curve[-1], 0.05, R_D, 0)
    reel(m, R_L, R_D, GRIP_D)
    y, x = -0.72, -0.3                                                       # horned dragon head around the reel
    m.ball((x - 0.02, y - 0.3, 0.05), 0.2, (R_L, R, R_D), 1, (0.95, 1.15, 0.9))      # skull, in front of the spool
    m.box((x - 0.02, y - 0.58, 0.0), (0.26, 0.34, 0.16), R)                           # snout
    m.box((x - 0.02, y - 0.56, -0.13), (0.22, 0.3, 0.07), R_D)                         # jaw
    m.box((x - 0.02, y - 0.74, 0.1), (0.2, 0.08, 0.06), R_D)                           # nostril ridge
    for s in (1, -1):
        m.prism((x - 0.02 + s * 0.09, y - 0.62, -0.08), (x - 0.02 + s * 0.09, y - 0.62, -0.17), 0.025, TOOTH, 4)
        m.sweep([Vector((x - 0.02 + s * 0.1, y - 0.25, 0.2)), Vector((x - 0.02 + s * 0.14, y - 0.08, 0.32)), Vector((x - 0.02 + s * 0.16, y + 0.15, 0.36))],
                [0.055, 0.035, 0.008], 5, HORN)                                         # horns sweep back over the reel
    g.ball((x - 0.2, y - 0.42, 0.11), 0.04, EYE, 0)
    guides(m, curve, radii, R_L, at=(0.3, 0.6, 0.85))
    return late_dragon(m, g, curve, radii)


def rod_void_caster(m, g):
    V, V_D, V_L = '18141f', '0f0c14', '2e2638'
    INSET, INSET_L = 'a04dff', 'd2a8ff'
    grip(m, [V_D, V_L], ridges=8)
    butt(m, V_L, seg=4)
    curve = rod_curve(n=10, bend=0.5)
    radii = taper(10, 0.13, 0.045)
    m.sweep(curve, radii, 4, [V, V_L] * 5, rot0=pi / 4)                     # angular shaft
    for i in (2, 5, 8):
        collar(m, curve, radii, i, 1.35, V_L, h=0.05, seg=4, rot=pi / 4)
    for sx in (1, -1):                                                       # violet insets
        line = side_line(curve, radii, sx, 0.0, frac=0.74, u0=0.05, u1=0.92)
        g.sweep(line, [0.02] * len(line), 4, INSET)
    g.prism(curve[-2], curve[-1] + (curve[-1] - curve[-2]) * 0.6, 0.06, INSET_L, 4)
    reel(m, V, V_L, V_D, seg=8)
    y = -0.72                                                                # nested-ring vortex
    for k, (R, tilt) in enumerate(((0.21, 0.0), (0.145, 0.35), (0.08, -0.35))):
        axis = Vector((1, tilt * 0.4, tilt))
        g.ring((-0.43 - 0.02 * k, y, 0), axis, R, 0.016, INSET if k != 1 else INSET_L, seg=12, seg2=4)
    g.ball((-0.49, y, 0), 0.035, INSET_L, 0)
    guides(m, curve, radii, V_L, at=(0.3, 0.6, 0.85))
    return late_void(m, g, curve, radii)


def rod_galaxy(m, g):
    N, N_D, N_L = '1c2a5c', '14204a', '2a3c7a'
    GOLD, GOLD_D = 'ffd24a', 'e6a10e'
    ARM, CORE = 'd99bff', 'fff3c8'
    grip(m, [N_D, GOLD_D])
    butt(m, GOLD_D)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 8, [N, N_L, N, N_D] * 3, rot0=pi / 8)
    for i in (2, 5, 8):                                                      # gold star fittings
        collar(m, curve, radii, i, 1.3, GOLD, seg=8, rot=pi / 8)
        t, up = frame(curve, i)
        p = curve[i] + up * radii[i] * 1.32
        m.leaf(p - t * 0.12, p + t * 0.12, 0.03, GOLD, GOLD_D, up=up, fold=0.6)
        m.leaf(p - XAX * 0.1, p + XAX * 0.1, 0.03, GOLD, GOLD_D, up=up, fold=0.6)
    for u in (0.15, 0.35, 0.62, 0.8):                                         # tiny star specks
        p, r, i = sample(curve, radii, u)
        g.ball(p - XAX * r * 0.95, 0.018, CORE, 0)
    g.ball(curve[-1], 0.055, CORE, 1)
    reel(m, N, GOLD, GOLD_D)
    y = -0.72                                                                # spiral-galaxy face
    for arm in (0, 1):
        pts = []
        for k in range(14):
            t = k / 13
            a = arm * pi + t * 2 * pi * 0.9
            r = 0.03 + 0.18 * t
            pts.append(Vector((-0.43, y + r * cos(a), r * sin(a))))
        g.sweep(pts, [0.03 * (1 - 0.6 * k / 13) for k in range(14)], 4, ARM)
    g.ball((-0.435, y, 0), 0.05, CORE, 1, (0.5, 1, 1))
    guides(m, curve, radii, GOLD, at=(0.3, 0.6, 0.85))
    return late_galaxy(m, g, curve, radii)


def rod_divine(m, g):
    IV, IV_D, IV_L = 'f6f0e0', 'e0d4b8', 'fffaf0'
    GOLD, GOLD_D = 'ffc83d', 'e6a10e'
    FEATHER, FEATHER_D = 'ffffff', 'dfe6f0'
    HALO = 'fff6c8'
    grip(m, [IV, GOLD])
    butt(m, GOLD_D)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.11, 0.04)
    m.sweep(curve, radii, 8, [IV, IV_L, IV, IV_D] * 3, rot0=pi / 8)
    for i in (1, 4, 7):
        collar(m, curve, radii, i, 1.3, GOLD, seg=8, rot=pi / 8)
    m.cyl((0, -GRIP_HALF - 0.01, 0), (0, -GRIP_HALF - 0.09, 0), 0.16, 0.13, 8, GOLD)     # guard ring
    for s in (1, -1):                                                        # feather guards
        for k, (ang, L) in enumerate(((35, 0.42), (60, 0.36), (85, 0.3))):
            d = Vector((s * sin(radians(ang)), 0.25, cos(radians(ang)))).normalized()
            b = Vector((s * 0.1, -GRIP_HALF - 0.05, 0.04))
            m.leaf(b, b + d * L, 0.07, FEATHER if k % 2 == 0 else FEATHER_D, FEATHER_D, up=(0, 1, 0), fold=0.3)
    t, up = frame(curve, len(curve) - 1)
    g.ring(curve[-1] + up * 0.12, up, 0.09, 0.014, HALO, seg=10, seg2=4)
    g.ball(curve[-1], 0.05, HALO, 1)
    reel(m, IV, GOLD, GOLD_D)
    guides(m, curve, radii, GOLD, at=(0.3, 0.6, 0.85))
    return late_divine(m, g, curve, radii)


def rod_celestial(m, g):
    M, M_D, M_L = '1a2050', '10153a', '28306e'
    SIL, SIL_D = 'd8dde8', 'b0b8c8'
    STAR = 'eef4ff'
    grip(m, [M_D, SIL_D])
    butt(m, SIL)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.11, 0.04)
    m.sweep(curve, radii, 8, [M, M_L, M, M_D] * 3, rot0=pi / 8)
    for i in (3, 6):
        collar(m, curve, radii, i, 1.25, SIL, seg=8, rot=pi / 8)
    for u in (0.3, 0.6, 0.85):                                                # star-shaped guides
        p, r, i = sample(curve, radii, u)
        t, up = frame(curve, i)
        c = p - up * (r + 0.13)
        m.box(p - up * (r + 0.05), (0.03, 0.03, 0.09), SIL_D)
        _, a, b = basis(t)
        pts = [c + (a * cos(2 * pi * k / 10) + b * sin(2 * pi * k / 10)) * (0.085 if k % 2 == 0 else 0.045) for k in range(10)]
        m.loop(pts, t, 0.014, 4, SIL)
    star4(g, curve[-1], Vector((-1, 0, 0.3)), 0.1, STAR)
    g.ball(curve[-1], 0.04, STAR, 0)
    reel(m, M_L, SIL, SIL_D)
    y = -0.72                                                                # silver crescent on the reel
    arc = [Vector((-0.44, y + cos(a) * 0.17, sin(a) * 0.17)) for a in [radians(x) for x in range(60, 330, 30)]]
    m.sweep(arc, [0.01, 0.03, 0.045, 0.055, 0.06, 0.055, 0.045, 0.03, 0.01][:len(arc)], 5, SIL, up=(1, 0, 0))
    return late_celestial(m, g, curve, radii)


def rod_cosmic(m, g):
    MAG, MAG_D, PUR, PUR_D = 'e04ab8', 'c0309a', '8e3fe0', '6a2fd6'
    RING, CORE = 'ffd0f0', 'fff0fa'
    GRIP, GRIP_D = '2a1238', '3e1a52'
    grip(m, [GRIP, GRIP_D])
    butt(m, PUR_D)
    curve = rod_curve(n=10, bend=0.55)
    radii = taper(10, 0.115, 0.04)
    m.sweep(curve, radii, 8, [MAG, MAG, MAG_D, MAG_D, PUR, PUR, PUR_D, PUR, PUR_D, PUR], rot0=pi / 8)
    for i in (2, 5, 8):
        collar(m, curve, radii, i, 1.3, PUR_D if i < 5 else MAG_D, seg=8, rot=pi / 8)
    for u in (0.2, 0.45, 0.7):
        p, r, i = sample(curve, radii, u)
        g.ball(p + XAX * r * 0.95, 0.02, CORE, 0)
    g.ball(curve[-1], 0.06, CORE, 1)
    reel(m, PUR_D, MAG, GRIP)
    y = -0.72                                                                # tilted ringed planet
    m.ball((-0.5, y, 0), 0.16, (MAG, MAG_D, PUR_D), 1)
    g.ring((-0.5, y, 0), (0.45, 0.55, 0.7), 0.27, 0.022, RING, seg=16, seg2=4)
    guides(m, curve, radii, MAG, at=(0.3, 0.6, 0.85))
    return late_cosmic(m, g, curve, radii)


# ---------------------------------------------------------------- late-game detail and auras
# Rods 9-16 and plants 11-15 get a unique silhouette feature plus "aura" geometry on the glow mesh
# (owner, 2026-12-02: late items must look worth the grind). Glow = <Item>_Neon in Studio.
def _orbit(g, centre, axis, R, n, fn, phase=0.0):
    axis, u, v = basis(axis)
    for k in range(n):
        a = phase + 2 * pi * k / n
        fn(Vector(centre) + (u * cos(a) + v * sin(a)) * R, (u * cos(a) + v * sin(a)), axis, k)


def late_magma(m, g, curve, radii):
    LAVA, LAVA_L, ROCK = 'ff6a1a', 'ffb03a', '3a3a3e'
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    for k in range(6):                                                       # flame crown
        a = 2 * pi * k / 6
        d = (up * cos(a) + XAX * sin(a)) * 0.6 + up * 0.8 - t * 0.2
        g.prism(tip, tip + d.normalized() * (0.28 + 0.12 * (k % 2)), 0.05, LAVA if k % 2 else LAVA_L, 4, a)
    g.prism(tip, tip + up * 0.5 - t * 0.1, 0.07, LAVA_L, 4)
    for i in (2, 5, 8):                                                      # lava drips under the plates
        _, upi = frame(curve, i)
        g.ball(curve[i] - upi * (radii[i] * 1.3 + 0.07), 0.045, LAVA, 0, (1, 1, 1.7))
    for i in (1, 4, 7):                                                      # chunky rock plates
        collar(m, curve, radii, i, 1.6, ROCK, h=0.05, seg=5, rot=0.4 * i)
    for k, u in enumerate((0.2, 0.35, 0.5, 0.65, 0.8, 0.92)):                # floating ember shards
        p, r, i = sample(curve, radii, u)
        _, upi = frame(curve, i)
        a = k * 2.1
        q = p + (upi * cos(a) + XAX * sin(a)) * (r + 0.3)
        g.prism(q, q + upi * 0.12 + Vector((0, -0.04, 0)), 0.03, LAVA_L if k % 2 else LAVA, 4, a)
    return tip


def late_dragon(m, g, curve, radii):
    R, R_D, WING, WING_D, HORN, EMBER = 'c81e2c', '9a1220', 'ff8a3a', 'b8461a', 'f3e3b3', 'ffb03a'
    for k in range(1, 10):                                                   # spine row
        t, up = frame(curve, k)
        b = curve[k] + up * radii[k] * 0.9
        m.prism(b, b + up * (0.16 - k * 0.008) + t * 0.08, radii[k] * 0.4, HORN, 4)
    p, r, i = sample(curve, radii, 0.22)                                     # bat wings on both sides
    t, up = frame(curve, i)
    for s in (1, -1):
        root = p + XAX * s * r
        ribs = [root + XAX * s * 0.55 + up * 0.55 + t * 0.15, root + XAX * s * 0.75 + up * 0.25 + t * 0.4, root + XAX * s * 0.6 + up * -0.05 + t * 0.6]
        prev = root + t * 0.7
        for k, tipr in enumerate(ribs):
            m.sweep([root, root.lerp(tipr, 0.5) + up * 0.08, tipr], [0.03, 0.025, 0.01], 4, R_D)
            V = m.bm.verts.new
            a, b, c = V(root), V(tipr), V(prev if k == 0 else ribs[k - 1])
            f1 = m.bm.faces.new((a, b, c))
            f2 = m.bm.faces.new((V(root + up * 0.004), V(ribs[k - 1] if k else prev), V(tipr + up * 0.004)))
            m._tag([f1], WING)
            m._tag([f2], WING_D)
    m.prism(Vector((0, GRIP_HALF + 0.08, 0)), Vector((0, GRIP_HALF + 0.42, 0.12)), 0.07, HORN, 4)   # tail spike
    y, x = -0.72, -0.34                                                      # bigger head with a glowing mouth
    m.ball((x, y - 0.34, 0.06), 0.24, (R, R, R_D), 1, (1.0, 1.2, 0.95))
    m.box((x, y - 0.66, 0.04), (0.3, 0.38, 0.16), R)
    m.box((x, y - 0.62, -0.14), (0.26, 0.34, 0.07), R_D)
    g.box((x, y - 0.62, -0.06), (0.2, 0.3, 0.06), EMBER)
    g.ball((x - 0.21, y - 0.46, 0.14), 0.055, 'ffd83a', 0)
    g.ball((x + 0.21, y - 0.46, 0.14), 0.055, 'ffd83a', 0)
    for k, u in enumerate((0.4, 0.6, 0.78, 0.9)):                            # ember sparks
        q, rr, ii = sample(curve, radii, u)
        g.ball(q + XAX * (0.25 if k % 2 else -0.25) + Vector((0, 0, 0.15)), 0.03, EMBER, 0)
    return curve[-1]


def late_void(m, g, curve, radii):
    INSET, INSET_L, HOLE = 'a04dff', 'd2a8ff', '05040a'
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    m.ball(tip + t * 0.08, 0.11, HOLE, 1)                                    # black-hole tip
    g.ring(tip + t * 0.08, (t + up * 0.6).normalized(), 0.2, 0.022, INSET, seg=16, seg2=4)
    g.ring(tip + t * 0.08, (t - XAX * 0.7).normalized(), 0.27, 0.014, INSET_L, seg=16, seg2=4)
    p, r, i = sample(curve, radii, 0.5)                                      # orbiting void shards
    ti, _ = frame(curve, i)
    def shard(q, d, ax, k):
        g.prism(q - d * 0.06, q + d * 0.1 + ax * 0.04, 0.045, INSET if k % 2 else INSET_L, 4, k)
    _orbit(g, p, ti, 0.42, 6, shard)
    zig = []                                                                 # rift line along the top
    for k in range(13):
        q, rr, ii = sample(curve, radii, 0.05 + 0.85 * k / 12)
        _, upk = frame(curve, ii)
        zig.append(q + upk * rr * 0.98 + XAX * (0.03 if k % 2 else -0.03))
    g.sweep(zig, [0.016] * len(zig), 4, INSET_L)
    return tip


def late_galaxy(m, g, curve, radii):
    PINK, BLUE, STAR = 'ff7ad9', '6ab8ff', 'fff3c8'
    rnd = random.Random(12)
    for k in range(22):                                                      # star cluster around the upper shaft
        p, r, i = sample(curve, radii, rnd.uniform(0.35, 1.0))
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-0.4, 0.4), rnd.uniform(-1, 1))).normalized()
        g.ball(p + d * rnd.uniform(0.18, 0.42), rnd.choice((0.018, 0.024, 0.03)), STAR if k % 3 else PINK, 0)
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    g.ring(tip, (t + up * 0.5).normalized(), 0.3, 0.02, PINK, seg=18, seg2=4)   # nebula rings
    g.ring(tip, (t - up * 0.6 + XAX * 0.3).normalized(), 0.22, 0.016, BLUE, seg=16, seg2=4)
    star4(g, tip + up * 0.12, -XAX, 0.16, STAR)
    return tip


def late_divine(m, g, curve, radii):
    FEATHER, FEATHER_D, GOLD, HALO = 'ffffff', 'dfe6f0', 'ffc83d', 'fff6c8'
    for s in (1, -1):                                                        # big angel wings at the guard
        for row, (L, n, z0) in enumerate(((0.9, 5, 0.1), (0.65, 4, 0.06), (0.42, 4, 0.02))):
            for k in range(n):
                ang = 20 + 120 * k / max(n - 1, 1)
                d = Vector((s * sin(radians(ang)), 0.35 + 0.1 * row, cos(radians(ang)))).normalized()
                b = Vector((s * 0.12, -GRIP_HALF - 0.06, z0))
                m.leaf(b, b + d * L * (1 - 0.12 * k / n), 0.08, FEATHER if (k + row) % 2 == 0 else FEATHER_D, FEATHER_D, up=(0, 1, 0), fold=0.3)
    fil = helix(curve, radii, 4.0, off=0.012)                                # gold filigree
    m.sweep(fil, [0.018] * len(fil), 4, GOLD)
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    g.ring(tip + up * 0.2, up, 0.17, 0.022, HALO, seg=16, seg2=4)            # bigger halo
    for k in range(6):                                                       # light rays
        a = 2 * pi * k / 6
        d = up * cos(a) + XAX * sin(a)
        g.prism(tip + d * 0.08, tip + d * 0.34, 0.025, HALO, 4)
    return tip


def late_celestial(m, g, curve, radii):
    SIL, STAR = 'd8dde8', 'eef4ff'
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    c = tip + up * 0.22 - t * 0.02                                           # big crescent moon over the tip
    arc = [c + (up * cos(a) + t * sin(a)) * 0.26 for a in [radians(x) for x in range(40, 330, 24)]]
    rad = [0.012 + 0.07 * sin(pi * k / (len(arc) - 1)) for k in range(len(arc))]
    g.sweep(arc, rad, 5, STAR, up=(1, 0, 0))
    fil = helix(curve, radii, 3.0, off=0.012)
    m.sweep(fil, [0.016] * len(fil), 4, SIL)
    p, r, i = sample(curve, radii, 0.55)                                     # ring of orbiting stars
    ti, _ = frame(curve, i)
    _orbit(g, p, ti, 0.4, 6, lambda q, d, ax, k: star4(g, q, -XAX, 0.07 + 0.02 * (k % 2), STAR))
    return tip


def late_cosmic(m, g, curve, radii):
    PLANETS = (('7ad1ff', '4a9fe0', '2f6fb0'), ('ffd36a', 'f0a63a', 'c47a1a'), ('9dff8a', '5fd65a', '3a9a3a'))
    RING, TAIL = 'ffd0f0', 'ff8ae6'
    for k, (u, off) in enumerate(((0.3, 0.38), (0.55, -0.4), (0.8, 0.34))):  # planets orbiting the shaft
        p, r, i = sample(curve, radii, u)
        _, upi = frame(curve, i)
        c = p + XAX * off + upi * 0.18
        m.ball(c, 0.09, PLANETS[k], 1)
        g.ring(c, (0.3, 0.5, 0.8), 0.15, 0.012, RING, seg=12, seg2=3)
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    g.cyl(tip, tip - t * 0.7 + up * 0.12, 0.08, 0.006, 6, TAIL)              # comet tail
    g.ring((-0.5, -0.72, 0), (1, 0.2, 0.2), 0.36, 0.014, TAIL, seg=18, seg2=3)
    return tip


def late_infinity(m, g, curve, radii):
    TURQ, TURQ_L, WHITE = '2ff0dc', 'a8fff5', 'ffffff'
    tip = curve[-1]
    t, up = frame(curve, len(curve) - 1)
    c = tip + up * 0.42                                                      # floating infinity sign over the tip
    a = 0.36
    pts = []
    for k in range(40):
        th = 2 * pi * k / 40
        s = 1 + sin(th) ** 2
        pts.append(c + t * (a * cos(th) / s) + up * (a * sin(th) * cos(th) / s))
    g.loop(pts, XAX, 0.035, 6, TURQ_L)
    for ph, key in ((0.0, TURQ), (pi, WHITE)):                               # double helix up the shaft
        h = helix(curve, radii, 5.0, off=0.05, phase=ph, u0=0.03, u1=0.95, steps=70)
        g.sweep(h, [0.016] * len(h), 4, key)
    for u in (0.3, 0.55, 0.8):                                               # rune rings
        p, r, i = sample(curve, radii, u)
        ti, _ = frame(curve, i)
        g.ring(p, ti, 0.24, 0.012, TURQ, seg=14, seg2=3)
        _orbit(g, p, ti, 0.24, 4, lambda q, d, ax, k: g.box(q, (0.05, 0.05, 0.05), TURQ_L))
    g.prism(tip, tip + t * 0.22, 0.08, TURQ_L, 4)                            # tip gem (double point)
    g.prism(tip, tip - t * 0.12, 0.08, TURQ_L, 4)
    p, r, i = sample(curve, radii, 0.65)                                     # orbiting crystal shards
    ti, _ = frame(curve, i)
    _orbit(g, p, ti, 0.48, 5, lambda q, d, ax, k: g.prism(q - d * 0.05, q + d * 0.12, 0.04, TURQ if k % 2 else WHITE, 4))
    return tip


def late_moonflower(m, g):
    MOON, STAR = 'f4f0d8', 'fff6c8'
    g.ball((-0.25, -0.1, 2.55), 0.16, MOON, 1)                               # glowing moon orb
    for k, p in enumerate(((-0.75, -0.2, 2.1), (0.55, -0.3, 1.4), (-0.6, -0.2, 1.2), (0.1, -0.4, 2.7))):
        star4(g, Vector(p), Vector((0.6, -0.8, 0.3)), 0.1 + 0.03 * (k % 2), STAR)
    _orbit(g, (-0.3, -0.1, 1.62), (0, 0, 1), 0.7, 8, lambda q, d, ax, k: g.ball(q + Vector((0, 0, 0.12 * (k % 2))), 0.03, STAR, 0))


def late_crystal_lotus(m, g):
    CR, CR_L = '4fe8ff', 'd8fbff'
    _orbit(g, (0, 0, 1.45), (0, 0, 1), 0.75, 6, lambda q, d, ax, k: g.prism(q + Vector((0, 0, 0.18)), q - Vector((0, 0, 0.12)), 0.07, CR if k % 2 else CR_L, 4, k))
    for R in (1.15, 1.4):                                                    # ripple rings
        g.ring((0, 0, 0.03), (0, 0, 1), R, 0.02, CR, seg=24, seg2=3)
    g.cyl((0, 0, 0.95), (0, 0, 1.9), 0.04, 0.005, 6, CR_L)                   # light beam


def late_starfruit(m, g):
    STAR, GOLD = 'fff6c8', 'ffd83a'
    _orbit(g, (0.0, 0.05, 0.6), (0.1, 0.2, 1), 1.15, 7, lambda q, d, ax, k: star4(g, q + Vector((0, 0, 0.15 * (k % 3))), Vector((0.5, -0.8, 0.4)), 0.08 + 0.03 * (k % 2), STAR))
    g.ring((0, 0.05, 0.02), (0, 0, 1), 1.15, 0.02, GOLD, seg=24, seg2=3)


def late_nebula_orchid(m, g):
    PINK, VIOLET, BLUE = 'ff8ad6', 'b48cff', '7ac8ff'
    f = Vector((0.32, -0.2, 1.62))
    for k in range(30):                                                      # nebula swirl
        t = k / 29
        a = t * 2 * pi * 1.5
        r = 0.35 + 0.45 * t
        g.ball(f + Vector((cos(a) * r, sin(a) * r * 0.6, (t - 0.5) * 0.5)), 0.022 + 0.02 * (k % 3 == 0), (PINK, VIOLET, BLUE)[k % 3], 0)
    m.leaf(Vector((-0.45, -0.3, 2.15)), Vector((-0.2, -0.35, 2.35)), 0.09, VIOLET, '6a2fd6')   # floating petals
    m.leaf(Vector((0.85, -0.1, 2.0)), Vector((1.05, -0.2, 2.2)), 0.08, PINK, '6a2fd6')


def late_world_tree(m, g):
    GOLD, TURQ, TURQ_L, LEAF = 'ffd83a', '2ff0dc', 'a8fff5', '8ce274'
    rnd = random.Random(15)
    for k in range(10):                                                      # glowing fruit in the canopy
        a = rnd.uniform(0, 2 * pi)
        z = rnd.uniform(1.45, 2.45)
        rr = 0.8 * (1 - (z - 1.45) / 1.4) + 0.25
        g.ball(Vector((cos(a) * rr, sin(a) * rr, z)), 0.07, GOLD if k % 2 else TURQ_L, 1)
    g.ring((0, 0, 0.03), (0, 0, 1), 1.25, 0.03, TURQ, seg=28, seg2=3)       # rune ring on the ground
    _orbit(g, (0, 0, 0.05), (0, 0, 1), 1.25, 8, lambda q, d, ax, k: g.box(q, (0.1, 0.1, 0.05), TURQ_L))
    _orbit(m, (0, 0, 1.9), (0, 0, 1), 1.15, 5, lambda q, d, ax, k: m.leaf(q, q + d.cross(Vector((0, 0, 1))) * 0.25 + Vector((0, 0, 0.08)), 0.09, LEAF, '4fbf4a'))
    for k in range(7):                                                       # rising light motes
        g.ball((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 2.7 + k * 0.12), 0.03, TURQ_L, 0)


LATE_PLANTS = {'Plant_11_Moonflower': late_moonflower, 'Plant_12_Crystal_Lotus': late_crystal_lotus,
               'Plant_13_Starfruit': late_starfruit, 'Plant_14_Nebula_Orchid': late_nebula_orchid,
               'Plant_15_World_Tree': late_world_tree}


# ---------------------------------------------------------------- registry
ITEMS = [  # (file name, display name, kind, builder)
    ('Plant_01_Carrot', 'Carrot', 'plant', plant_carrot),
    ('Plant_02_Strawberry', 'Strawberry', 'plant', plant_strawberry),
    ('Plant_03_Blueberry', 'Blueberry', 'plant', plant_blueberry),
    ('Plant_04_Sunflower', 'Sunflower', 'plant', plant_sunflower),
    ('Plant_05_Bamboo', 'Bamboo', 'plant', plant_bamboo),
    ('Plant_06_Golden_Apple', 'Golden Apple', 'plant', plant_golden_apple),
    ('Plant_07_Frostberry', 'Frostberry', 'plant', plant_frostberry),
    ('Plant_08_Coral_Bloom', 'Coral Bloom', 'plant', plant_coral_bloom),
    ('Plant_09_Ember_Pepper', 'Ember Pepper', 'plant', plant_ember_pepper),
    ('Plant_10_Ancient_Fern', 'Ancient Fern', 'plant', plant_ancient_fern),
    ('Plant_11_Moonflower', 'Moonflower', 'plant', plant_moonflower),
    ('Plant_12_Crystal_Lotus', 'Crystal Lotus', 'plant', plant_crystal_lotus),
    ('Plant_13_Starfruit', 'Starfruit', 'plant', plant_starfruit),
    ('Plant_14_Nebula_Orchid', 'Nebula Orchid', 'plant', plant_nebula_orchid),
    ('Plant_15_World_Tree', 'World Tree', 'plant', plant_world_tree),
    ('Rod_01_Twig_Caster', 'Twig Caster', 'rod', rod_twig_caster),
    ('Rod_02_Bamboo_Rod', 'Bamboo Rod', 'rod', rod_bamboo),
    ('Rod_03_Vine_Caster', 'Vine Caster', 'rod', rod_vine_caster),
    ('Rod_04_Woodland_Rod', 'Woodland Rod', 'rod', rod_woodland),
    ('Rod_05_Iron_Caster', 'Iron Caster', 'rod', rod_iron_caster),
    ('Rod_06_Golden_Rod', 'Golden Rod', 'rod', rod_golden),
    ('Rod_07_Frost_Rod', 'Frost Rod', 'rod', rod_frost),
    ('Rod_08_Crystal_Caster', 'Crystal Caster', 'rod', rod_crystal_caster),
    ('Rod_09_Magma_Rod', 'Magma Rod', 'rod', rod_magma),
    ('Rod_10_Dragon_Rod', 'Dragon Rod', 'rod', rod_dragon),
    ('Rod_11_Void_Caster', 'Void Caster', 'rod', rod_void_caster),
    ('Rod_12_Galaxy_Rod', 'Galaxy Rod', 'rod', rod_galaxy),
    ('Rod_13_Divine_Rod', 'Divine Rod', 'rod', rod_divine),
    ('Rod_14_Celestial_Rod', 'Celestial Rod', 'rod', rod_celestial),
    ('Rod_15_Cosmic_Rod', 'Cosmic Rod', 'rod', rod_cosmic),
    ('Rod_16_Infinity_Rod', 'Infinity Rod', 'rod', rod_infinity),
]
BY_NAME = {i[0]: i for i in ITEMS}


def _coll(name, kind):
    parent = bpy.data.collections['AAA_' + ('Plants' if kind == 'plant' else 'Rods')]
    c = bpy.data.collections.get(name)
    if c:
        for o in list(c.objects):
            me = o.data
            bpy.data.objects.remove(o, do_unlink=True)
            if me and me.users == 0:
                bpy.data.meshes.remove(me)
    else:
        c = bpy.data.collections.new(name)
        parent.children.link(c)
    return c


def build(names=None):
    sc = scene()
    out = {}
    for name in names or [i[0] for i in ITEMS]:
        fname, display, kind, fn = BY_NAME[name]
        c = _coll(fname, kind)
        m, g = Mesh(), Mesh()
        tip = fn(m, g)
        if fname in LATE_PLANTS:
            LATE_PLANTS[fname](m, g)
        ob = m.to_object(fname, c)
        if len(g.bm.faces):
            neon = g.to_object(fname + '_Neon', c, glow=True)
            neon.parent = ob
        else:
            g.bm.free()
        if kind == 'plant':  # bottom-centre pivot: lowest point on z = 0, centred in x/y
            vs = [v.co for v in ob.data.vertices]
            cx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
            cy = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
            shift = Matrix.Translation((-cx, -cy, -min(v.z for v in vs)))
            for o in c.objects:
                o.data.transform(shift)
        ob['display_name'] = display
        ob['kind'] = kind
        if tip is not None:
            ob['tip'] = list(tip)
            ob['grip_end'] = [0.0, GRIP_HALF, 0.0]
        tris = sum(len(p.vertices) - 2 for o in c.objects for p in o.data.polygons)
        dims = [round(v, 3) for v in ob.dimensions]
        out[fname] = dict(tris=tris, size=dims)
    palette_image()
    return out


# ---------------------------------------------------------------- export, check, icons
def _objs(fname):
    return list(bpy.data.collections[fname].objects)


def _path(fname, ext):
    sub = 'plants' if fname.startswith('Plant') else 'rods'
    if ext == 'png':
        sub = 'icons'
    d = os.path.join(EXPORT, sub)
    os.makedirs(d, exist_ok=True)
    return os.path.join(d, fname + '.' + ext)


def export(names=None):
    sc = scene()
    win = bpy.context.window or bpy.context.window_manager.windows[0]
    prev = win.scene
    win.scene = sc
    done = []
    try:
        for fname in names or [i[0] for i in ITEMS]:
            vl = sc.view_layers[0]
            with bpy.context.temp_override(window=win, scene=sc, view_layer=vl):
                for o in sc.objects:
                    o.select_set(False)
                for o in _objs(fname):
                    o.select_set(True)
                vl.objects.active = bpy.data.objects[fname]
                bpy.ops.export_scene.fbx(filepath=_path(fname, 'fbx'), use_selection=True, object_types={'MESH'},
                                         apply_scale_options='FBX_SCALE_UNITS', global_scale=1.0,
                                         axis_forward='Z', axis_up='Y', use_mesh_modifiers=True,
                                         mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False,
                                         path_mode='COPY', embed_textures=True)
            done.append(_path(fname, 'fbx'))
    finally:
        win.scene = prev
    return done


def check(names=None):
    """Re-import each FBX into a throwaway scene and report bounds, meshes, materials, textures."""
    win = bpy.context.window or bpy.context.window_manager.windows[0]
    prev = win.scene
    tmp = bpy.data.scenes.new('AAA_ImportCheck')
    win.scene = tmp
    report = {}
    try:
        for fname in names or [i[0] for i in ITEMS]:
            before_m, before_i = set(bpy.data.materials), set(bpy.data.images)
            with bpy.context.temp_override(window=win, scene=tmp, view_layer=tmp.view_layers[0]):
                bpy.ops.import_scene.fbx(filepath=_path(fname, 'fbx'))
            obs = [o for o in tmp.objects if o.type == 'MESH']
            pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
            size = [round(max(p[k] for p in pts) - min(p[k] for p in pts), 3) for k in range(3)]
            mats = sorted({s.material.name for o in obs for s in o.material_slots if s.material})
            imgs = [i.name for i in set(bpy.data.images) - before_i]
            report[fname] = dict(meshes=[o.name for o in obs], size_xyz=size,
                                 tris=sum(len(p.vertices) - 2 for o in obs for p in o.data.polygons),
                                 materials=mats, textures=imgs)
            for o in list(tmp.objects):
                me = o.data
                bpy.data.objects.remove(o, do_unlink=True)
                if me and me.users == 0 and isinstance(me, bpy.types.Mesh):
                    bpy.data.meshes.remove(me)
            for m_ in set(bpy.data.materials) - before_m:
                if m_.users == 0:
                    bpy.data.materials.remove(m_)
            for i_ in set(bpy.data.images) - before_i:
                if i_.users == 0:
                    bpy.data.images.remove(i_)
    finally:
        win.scene = prev
        bpy.data.scenes.remove(tmp)
    return report


def _studio(sc):
    if not sc.camera:
        cam = bpy.data.objects.new('ItemCam', bpy.data.cameras.new('ItemCam'))
        sc.collection.objects.link(cam)
        sc.camera = cam
        cam.data.type = 'ORTHO'
        cam.data.clip_end = 500
    for n, energy, loc, col in (('ItemKey', 4.0, (2, -3, 5), (1, 0.97, 0.92)), ('ItemFill', 1.6, (-4, -2, 2), (0.85, 0.9, 1.0)), ('ItemRim', 2.5, (1, 4, 3), (1, 1, 1))):
        if n not in sc.objects:
            L = bpy.data.objects.new(n, bpy.data.lights.new(n, 'SUN'))
            sc.collection.objects.link(L)
            L.data.energy = energy
            L.data.color = col
            L.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    if not sc.world:
        w = bpy.data.worlds.new('AAA_ItemWorld')
        w.use_nodes = True
        bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
        bg.inputs['Color'].default_value = (0.75, 0.78, 0.82, 1)
        bg.inputs['Strength'].default_value = 0.7
        sc.world = w
    try:
        sc.render.engine = 'BLENDER_EEVEE'
    except TypeError:
        pass
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 512
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = 'Standard'


def icons(names=None):
    """Square transparent shop icons from a consistent 3/4 camera (rods: grip lower-left, tip upper-right)."""
    sc = scene()
    _studio(sc)
    cam = sc.camera
    names = names or [i[0] for i in ITEMS]
    allc = [i[0] for i in ITEMS if i[0] in bpy.data.collections]
    out = []
    for fname in names:
        for other in allc:
            bpy.data.collections[other].hide_render = other != fname
        ob = bpy.data.objects[fname]
        rod = fname.startswith('Rod')
        old = ob.rotation_euler.copy()
        if rod:
            ob.rotation_euler = (radians(-38), 0, 0)
            eye = Vector((-1.0, -0.28, 0.30)).normalized()
        else:
            eye = Vector((0.62, -0.78, 0.42)).normalized()
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(c) for o in _objs(fname) for c in o.bound_box]
        centre = sum(pts, Vector()) / len(pts)
        rot = (-eye).to_track_quat('-Z', 'Y')
        right, up = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
        xs = [(p - centre).dot(right) for p in pts]
        ys = [(p - centre).dot(up) for p in pts]
        span = max(max(xs) - min(xs), max(ys) - min(ys))
        centre += right * (max(xs) + min(xs)) / 2 + up * (max(ys) + min(ys)) / 2
        cam.location = centre + eye * 50
        cam.rotation_euler = rot.to_euler()
        cam.data.ortho_scale = span * 1.22
        sc.render.filepath = _path(fname, 'png')
        win = bpy.context.window or bpy.context.window_manager.windows[0]
        with bpy.context.temp_override(window=win, scene=sc):
            bpy.ops.render.render(write_still=True, scene=sc.name)
        ob.rotation_euler = old
        out.append(sc.render.filepath)
    for other in allc:
        bpy.data.collections[other].hide_render = False
    return out


def manifest():
    rows = []
    for fname, display, kind, _ in ITEMS:
        ob = bpy.data.objects.get(fname)
        if not ob:
            continue
        neon = bpy.data.objects.get(fname + '_Neon')
        row = dict(display=display, kind=kind, fbx=os.path.relpath(_path(fname, 'fbx'), ROOT).replace('\\', '/'),
                   icon=os.path.relpath(_path(fname, 'png'), ROOT).replace('\\', '/'),
                   size_studs=[round(v, 3) for v in ob.dimensions], neon_mesh=neon.name if neon else None)
        if kind == 'rod':
            row.update(origin='grip middle', grip_end=list(ob.get('grip_end')), tip=[round(v, 3) for v in ob.get('tip')])
        else:
            row.update(origin='bottom centre (ground at z = 0)')
        rows.append(row)
    data = dict(units='1 Blender unit = 1 stud (FBX: Apply Scalings = FBX Units Scale, Z forward, Y up)',
                rod_axes='rod points along Blender -Y (front), tip curves up +Z, reel on -X; grip middle at the origin',
                palette='items_palette.png (embedded in every FBX); faces sample swatch centres, Closest filtering',
                items=rows)
    os.makedirs(EXPORT, exist_ok=True)
    with open(os.path.join(EXPORT, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=2)
    return os.path.join(EXPORT, 'manifest.json')


def save_blend():
    os.makedirs(SOURCE, exist_ok=True)
    path = os.path.join(SOURCE, 'Attract_an_Animal_Models.blend')
    bpy.data.libraries.write(path, {scene()}, fake_user=True)
    return path


def show(fname=None):
    """Switch the window to the items scene and frame an item (or all) in Material Preview."""
    sc = scene()
    win = bpy.context.window or bpy.context.window_manager.windows[0]
    win.scene = sc
    obs = _objs(fname) if fname else [o for o in sc.objects if o.type == 'MESH']
    for o in sc.objects:  # items share the origin: show only the one being looked at
        if o.type == 'MESH':
            o.hide_set(o not in obs)
    for area in win.screen.areas:
        if area.type == 'VIEW_3D':
            area.spaces.active.shading.type = 'MATERIAL'
            region = next((r for r in area.regions if r.type == 'WINDOW'), None)
            for o in sc.objects:
                o.select_set(o in obs)
            with bpy.context.temp_override(window=win, area=area, region=region, scene=sc, view_layer=sc.view_layers[0]):
                bpy.ops.view3d.view_selected()
