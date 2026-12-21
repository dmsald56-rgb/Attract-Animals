# Live driver for the lihfolk-stud-voxel pack inside the owner's open Blender (Blender MCP, D-044).
#
# The pack's studlib.py is written for headless runs: it resets Blender to factory settings first and
# saves over the open file at the end. This driver runs the same builder code in the live session,
# safely: each pet gets its own scene ("AAA_<Name>"), the owner's other scenes are never touched,
# a rebuild clears only that pet's previous datablocks, and export writes only the pet's scene.
# The skill files are not modified (the source is read and patched in memory).
#
# Use from Blender MCP (execute_blender_code):
#   import runpy; L = runpy.run_path(r"<project>/tools/live_stud.py")
#   L["run"](r"<project>/assets/source/animals/meadow/pig.py", "blockout")   # silhouette only
#   L["run"](r"<project>/assets/source/animals/meadow/pig.py", "build")      # full detail + clips
#   L["run"](creature, "export", r"<project>/assets/export/animals/pig")      # + Data/Clips/json/.blend
#   L["showcase"]("Pig", r"<outdir>/showcase")                                 # studio renders
import bpy, os, re, sys, types, math
from mathutils import Vector

STUDLIB = os.path.join(os.path.expanduser('~'), '.claude', 'skills', 'lihfolk-stud-voxel', 'scripts', 'studlib.py')


def _name_of(creature):
    m = re.search(r"^NAME\s*=\s*'([^']+)'", open(creature, encoding='utf-8').read(), re.M)
    if not m:
        raise ValueError('creature file has no NAME')
    return m.group(1)


def _clear(name):
    """Remove a previous build of this pet (its scene and its own datablocks only)."""
    scn = bpy.data.scenes.get('AAA_' + name)
    if scn:
        for o in list(scn.collection.all_objects):
            bpy.data.objects.remove(o, do_unlink=True)
        if len(bpy.data.scenes) > 1:
            for w in bpy.context.window_manager.windows:
                if w.scene == scn:
                    w.scene = next(s for s in bpy.data.scenes if s != scn)
            bpy.data.scenes.remove(scn)
    own = lambda n, base: n == base or n.startswith(base + '.')
    for a in list(bpy.data.actions):
        if a.name.startswith(name + '_'):
            bpy.data.actions.remove(a)
    for m in list(bpy.data.meshes):
        if own(m.name, name) and m.users == 0:
            bpy.data.meshes.remove(m)
    for a in list(bpy.data.armatures):
        if own(a.name, name + 'Rig') and a.users == 0:
            bpy.data.armatures.remove(a)
    for m in list(bpy.data.materials):
        if own(m.name, name + 'Stud') and m.users == 0:
            bpy.data.materials.remove(m)
    for n in ('Studio_' + name, 'StudioFloor_' + name):
        if bpy.data.worlds.get(n) and bpy.data.worlds[n].users == 0:
            bpy.data.worlds.remove(bpy.data.worlds[n])
        if bpy.data.materials.get(n) and bpy.data.materials[n].users == 0:
            bpy.data.materials.remove(bpy.data.materials[n])


def _patched_source(studlib):
    src = open(studlib, encoding='utf-8').read()
    reps = [
        ("argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []", "argv = __LIVE_ARGV__"),
        ("bpy.ops.wm.read_factory_settings(use_empty=True)\nsc = bpy.context.scene", "sc = __LIVE_SCENE__"),
        ("tx.image = bpy.data.images.load(STUD_PNG)", "tx.image = bpy.data.images.load(STUD_PNG, check_existing=True)"),
        ("def box(c, s, k, bone, rot=(0, 0, 0), R=None):\n",
         "def box(c, s, k, bone, rot=(0, 0, 0), R=None):\n    if __LIVE_FILTER__ is not None and not __LIVE_FILTER__(s, k): return\n"),
    ]
    for a, b in reps:
        if a not in src:
            raise RuntimeError('studlib changed; cannot patch: ' + a[:50])
        src = src.replace(a, b, 1)
    cut = src.index("if MODE in ('all', 'render'): render_all()")
    src = src[:cut] + (
        "if MODE in ('all', 'export'):\n"
        "    os.makedirs(OUT, exist_ok=True); export()\n"
        "    bpy.data.libraries.write(os.path.join(OUT, C.NAME + '.blend'), {sc}, fake_user=True)\n"
        "tris = sum(len(p.vertices) - 2 for p in me.polygons)\n"
        "LIVE_RESULT = (C.NAME, len(BOXES), tris, len(BONES))\n")
    return src


def studio(scene, target_obj):
    """Grey studio in the pet's scene: grid floor, dark backdrop, soft key + fill + rim, 3/4 camera."""
    pts = [target_obj.matrix_world @ Vector(c) for c in target_obj.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre, size = (lo + hi) / 2, max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
    name = target_obj.name
    w = bpy.data.worlds.new('Studio_' + name); scene.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs['Color'].default_value = (0.045, 0.048, 0.055, 1)
    fm = bpy.data.meshes.new('StudioFloor_' + name); R = 40
    fm.from_pydata([(-R, -R, 0), (R, -R, 0), (R, R, 0), (-R, R, 0)], [], [(0, 1, 2, 3)])
    floor = bpy.data.objects.new('StudioFloor', fm); scene.collection.objects.link(floor)
    mat = bpy.data.materials.new('StudioFloor_' + name); mat.use_nodes = True; nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); bsdf.inputs['Roughness'].default_value = 0.9
    tc = nt.nodes.new('ShaderNodeTexCoord'); br = nt.nodes.new('ShaderNodeTexBrick')
    br.offset = 0.0; br.squash = 1.0
    for k, v in (('Color1', (0.22, 0.225, 0.235, 1)), ('Color2', (0.22, 0.225, 0.235, 1)), ('Mortar', (0.15, 0.155, 0.165, 1))):
        br.inputs[k].default_value = v
    br.inputs['Scale'].default_value = 8.0 / max(size, 0.5); br.inputs['Mortar Size'].default_value = 0.02
    br.inputs['Brick Width'].default_value = 1.0; br.inputs['Row Height'].default_value = 1.0
    nt.links.new(tc.outputs['Object'], br.inputs['Vector']); nt.links.new(br.outputs['Color'], bsdf.inputs['Base Color'])
    fm.materials.append(mat)

    def light(n, energy, loc, sz, colour=(1, 1, 1)):
        L = bpy.data.objects.new(n, bpy.data.lights.new(n + '_' + name, 'AREA')); scene.collection.objects.link(L)
        L.data.energy = energy * size * size; L.data.size = sz * size; L.data.color = colour
        L.location = centre + Vector(loc) * size
        L.rotation_euler = (centre - L.location).to_track_quat('-Z', 'Y').to_euler()
    light('Key', 150, (0.3, -0.6, 2.2), 2.2)
    light('Fill', 55, (-1.6, -1.2, 0.8), 2.0, (0.85, 0.9, 1.0))
    light('Rim', 70, (0.4, 1.8, 1.2), 1.2)
    cam = bpy.data.objects.new('ShowCam', bpy.data.cameras.new('ShowCam_' + name)); scene.collection.objects.link(cam)
    scene.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = size / 0.70; cam.data.clip_end = 1000
    scene['live_centre'] = list(centre); scene['live_size'] = size
    aim(scene, -38, 18)
    for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            scene.render.engine = e
            break
        except TypeError:
            pass
    scene.render.resolution_x = scene.render.resolution_y = 1000
    scene.view_settings.view_transform = 'Standard'


def aim(scene, yaw, pitch):
    """Point the showcase camera: yaw 0 = front (-Y), -90 = left side, 180 = back."""
    centre, size = Vector(scene['live_centre']), scene['live_size']
    d = Vector((math.sin(math.radians(yaw)) * math.cos(math.radians(pitch)),
                -math.cos(math.radians(yaw)) * math.cos(math.radians(pitch)), math.sin(math.radians(pitch))))
    cam = scene.camera; cam.location = centre + d * (size * 20)
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()


def _frame_viewport(scene, obj):
    for win in bpy.context.window_manager.windows:
        if win.scene != scene:
            continue
        for area in win.screen.areas:
            if area.type != 'VIEW_3D':
                continue
            space = area.spaces.active
            space.shading.type = 'MATERIAL'
            region = next((r for r in area.regions if r.type == 'WINDOW'), None)
            for o in scene.objects:
                o.select_set(o == obj)
            scene.view_layers[0].objects.active = obj
            # 3/4 front view from slightly above (front = -Y), then fit the pet
            d = Vector((-0.55, -0.75, 0.40)).normalized()
            space.region_3d.view_perspective = 'PERSP'
            space.region_3d.view_rotation = (-d).to_track_quat('-Z', 'Y')
            if region:
                with bpy.context.temp_override(window=win, area=area, region=region, scene=scene, view_layer=scene.view_layers[0]):
                    bpy.ops.view3d.view_selected()


def run(creature, mode='build', out=None, studlib=STUDLIB):
    """mode: 'blockout' (big volumes only), 'build' (everything + clips), 'export' (build + files)."""
    name = _name_of(creature)
    _clear(name)
    scene = bpy.data.scenes.new('AAA_' + name)
    win = bpy.context.window or bpy.context.window_manager.windows[0]
    win.scene = scene
    filt = None
    if mode == 'blockout':
        filt = lambda s, k: min(s) >= 0.06 and k not in ('EY', 'IR', 'WH', 'PK', 'NS')
    live_mode = 'export' if mode == 'export' else 'build'
    out = out or os.path.join(os.path.dirname(creature), 'out', name)
    mod = types.ModuleType('studlive_' + name.lower())
    mod.__file__ = studlib
    mod.__dict__.update(__LIVE_ARGV__=[creature, live_mode, out], __LIVE_SCENE__=scene, __LIVE_FILTER__=filt)
    sys.modules[mod.__name__] = mod
    with bpy.context.temp_override(window=win, scene=scene, view_layer=scene.view_layers[0]):
        exec(compile(_patched_source(studlib), studlib, 'exec'), mod.__dict__)
    obj = bpy.data.objects.get(name) if bpy.data.objects.get(name) in list(scene.objects) else next(o for o in scene.objects if o.type == 'MESH')
    studio(scene, obj)
    _frame_viewport(scene, obj)
    return mod.__dict__.get('LIVE_RESULT')


def showcase(name, outdir):
    """Render hero 3/4 + front + side + back of the live pet scene into outdir (showcase_*.png)."""
    scene = bpy.data.scenes['AAA_' + name]
    os.makedirs(outdir, exist_ok=True)
    rig = bpy.data.objects.get(name + 'Rig')
    if rig and rig.animation_data:
        rig.animation_data.action = None
    for n, yaw, pitch in (('hero', -38, 18), ('front', 0, 10), ('side', -90, 8), ('back', 180, 12)):
        aim(scene, yaw, pitch)
        scene.render.filepath = os.path.join(outdir, 'showcase_%s.png' % n)
        with bpy.context.temp_override(scene=scene):
            bpy.ops.render.render(write_still=True, scene=scene.name)
    aim(scene, -38, 18)
    return outdir
