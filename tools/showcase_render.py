# Showcase render for a built stud-voxel animal (docs/Animal Blueprint.md render rules, D-040).
# Run headless:  blender-launcher.exe -b <Name>.blend --python tools/showcase_render.py -- <outdir>
# Opens the exported .blend (rig + mesh at rest), replaces world/lights/floor with a neutral studio:
# medium-grey floor with a subtle stud grid, dark-grey backdrop, soft overhead key + rim light,
# contact shadows, orthographic 3/4 hero shot from slightly above plus front, side and rear previews.
# Writes showcase_hero.png, showcase_front.png, showcase_side.png, showcase_back.png into <outdir>;
# tools/showcase_sheet.py combines them. Blender stdout is not captured by the launcher, so errors
# go to <outdir>/showcase_error.txt.
import bpy, math, os, sys, traceback
from mathutils import Vector

OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else os.getcwd()
os.makedirs(OUT, exist_ok=True)

try:
    sc = bpy.context.scene
    for o in list(sc.objects):
        if o.type in ('LIGHT', 'CAMERA') or o.name in ('Ground', 'Dummy'):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in sc.objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) / 2
    size = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)

    for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sc.render.resolution_x, sc.render.resolution_y = 1000, 1000
    sc.view_settings.view_transform = 'Standard'
    try:
        sc.eevee.use_shadows = True
    except Exception:
        pass

    # dark-grey backdrop
    w = bpy.data.worlds.new('Studio'); sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs['Color'].default_value = (0.045, 0.048, 0.055, 1)
    bg.inputs['Strength'].default_value = 1.0

    # medium-grey floor with a subtle grid (brick texture, no offset = square grid)
    fm = bpy.data.meshes.new('Floor')
    R = 60
    fm.from_pydata([(-R, -R, 0), (R, -R, 0), (R, R, 0), (-R, R, 0)], [], [(0, 1, 2, 3)])
    floor = bpy.data.objects.new('Floor', fm); sc.collection.objects.link(floor)
    mat = bpy.data.materials.new('FloorGrid'); mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Roughness'].default_value = 0.9
    tc = nt.nodes.new('ShaderNodeTexCoord')
    brick = nt.nodes.new('ShaderNodeTexBrick')
    brick.offset = 0.0
    brick.squash = 1.0
    brick.inputs['Color1'].default_value = (0.22, 0.225, 0.235, 1)
    brick.inputs['Color2'].default_value = (0.22, 0.225, 0.235, 1)
    brick.inputs['Mortar'].default_value = (0.15, 0.155, 0.165, 1)
    brick.inputs['Scale'].default_value = 8.0 / max(size, 0.5)
    brick.inputs['Mortar Size'].default_value = 0.02
    brick.inputs['Brick Width'].default_value = 1.0
    brick.inputs['Row Height'].default_value = 1.0
    nt.links.new(tc.outputs['Object'], brick.inputs['Vector'])
    nt.links.new(brick.outputs['Color'], bsdf.inputs['Base Color'])
    fm.materials.append(mat)

    # soft overhead key (large area light), gentle fill, rim light from behind
    def light(name, kind, energy, loc, size_=None, colour=(1, 1, 1)):
        L = bpy.data.objects.new(name, bpy.data.lights.new(name, kind))
        sc.collection.objects.link(L)
        L.data.energy = energy
        L.data.color = colour
        if size_ is not None:
            L.data.size = size_
        L.location = centre + Vector(loc) * size
        d = centre - L.location
        L.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        return L

    light('Key', 'AREA', 150 * size * size, (0.3, -0.6, 2.2), size_=2.2 * size)
    light('Fill', 'AREA', 55 * size * size, (-1.6, -1.2, 0.8), size_=2.0 * size, colour=(0.85, 0.9, 1.0))
    light('Rim', 'AREA', 70 * size * size, (0.4, 1.8, 1.2), size_=1.2 * size)

    cam = bpy.data.objects.new('ShowCam', bpy.data.cameras.new('ShowCam'))
    sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = size / 0.70          # animal fills ~70 % of the frame
    cam.data.clip_end = 1000

    def shoot(name, yaw, pitch):
        d = Vector((math.sin(math.radians(yaw)) * math.cos(math.radians(pitch)),
                    -math.cos(math.radians(yaw)) * math.cos(math.radians(pitch)),
                    math.sin(math.radians(pitch))))
        cam.location = centre + d * (size * 20)
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(OUT, f'showcase_{name}.png')
        bpy.ops.render.render(write_still=True)

    # front = -Y. Hero: 3/4 front from slightly above eye level.
    shoot('hero', -38, 18)
    shoot('front', 0, 10)
    shoot('side', -90, 8)
    shoot('back', 180, 12)
except Exception:
    with open(os.path.join(OUT, 'showcase_error.txt'), 'w') as f:
        f.write(traceback.format_exc())
