"""Builds the Hearthmoor hero as a GLB with hand-painted (baked) textures.

Run:  blender -b -P tools/blender/build_hero.py -- assets/models/hero/hero.glb

Everything is written in Godot coordinates (Y up, the hero faces -Z) and
converted to Blender's Z-up on the way in; the glTF exporter converts back.

Node naming contract with scripts/hero.gd:
  pivots (empties): rig hips torso head arm_l arm_r forearm_l forearm_r
                    hand_l hand_r grip_r leg_l leg_r shin_l shin_r
                    shoulder_l shoulder_r cape cape_low eyes_l eyes_r
                    tool_staff tool_axe tool_pick staff_orb
  meshes named  g_<Slot>_<role>_<name>  are gear overlays (hidden until that
  slot is equipped, tinted with the set's colours; role = main|trim|cloth).
  meshes named  hideon_<Slot>_<name>  are hidden while <Slot> is equipped.
"""
import bpy, bmesh, math, sys, os, random
from mathutils import Vector

random.seed(7)
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/hero.glb"

# ---------------------------------------------------------------- scene setup
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
world = bpy.data.worlds.new("w")
scene.world = world


def g2b(v):
    """Godot (x, y-up, z) -> Blender (x, y, z-up)."""
    return (v[0], -v[2], v[1])


# ---------------------------------------------------------------- objects
OBJS = []          # (obj, kind, size)


def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    o.empty_display_size = 0.05
    scene.collection.objects.link(o)
    if parent is not None:
        o.parent = parent
    o.location = g2b(loc)
    return o


def mesh_obj(name, verts, faces, parent, kind, size=256, subdiv=1, loc=(0, 0, 0), uvs=None, solid=0.0):
    me = bpy.data.meshes.new(name)
    me.from_pydata([g2b(v) for v in verts], [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if uvs is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    o.parent = parent
    o.location = g2b(loc)
    if solid > 0:
        m = o.modifiers.new("solid", "SOLIDIFY")
        m.thickness = solid
        m.offset = 0
    if subdiv > 0:
        m = o.modifiers.new("sub", "SUBSURF")
        m.levels = subdiv
        m.render_levels = subdiv
    for p in me.polygons:
        p.use_smooth = True
    OBJS.append((o, kind, size, uvs is not None))
    return o


def lathe(rings, seg=16, cap_top=True, cap_bot=True, xf=None):
    """rings: (h, rx, rz, cx=0, cz=0, p=2). Superellipse cross sections stacked on Y."""
    verts, faces = [], []
    for r in rings:
        h, rx, rz = r[0], r[1], r[2]
        cx = r[3] if len(r) > 3 else 0.0
        cz = r[4] if len(r) > 4 else 0.0
        p = r[5] if len(r) > 5 else 2.0
        for j in range(seg):
            a = 2 * math.pi * j / seg
            c, s = math.cos(a), math.sin(a)
            x = rx * math.copysign(abs(c) ** (2.0 / p), c)
            z = rz * math.copysign(abs(s) ** (2.0 / p), s)
            verts.append((cx + x, h, cz + z))
    n = len(rings)
    for i in range(n - 1):
        for j in range(seg):
            a = i * seg + j
            b = i * seg + (j + 1) % seg
            faces.append((a, b, b + seg, a + seg))
    if cap_bot:
        faces.append(tuple(range(seg))[::-1])
    if cap_top:
        faces.append(tuple(range((n - 1) * seg, n * seg)))
    if xf:
        verts = [xf(v) for v in verts]
    return verts, faces


def ball(c, r, seg=12, rings=8):
    rs = []
    for i in range(rings + 1):
        t = math.pi * i / rings
        rs.append((c[1] - r[1] * math.cos(t), max(1e-3, r[0] * math.sin(t)), max(1e-3, r[2] * math.sin(t)), c[0], c[2]))
    return lathe(rs, seg)


def box(c, s, p=6.0, seg=16):
    return lathe([(c[1] - s[1] / 2, s[0] / 2, s[2] / 2, c[0], c[2], p),
                  (c[1] + s[1] / 2, s[0] / 2, s[2] / 2, c[0], c[2], p)], seg)


def sheet(w_top, w_bot, length, nx, ny, curve=0.0, flare=0.0, z0=0.0, back=False, point=0.0):
    """A hanging cloth panel from y=0 down to -length. Returns verts, faces, uvs."""
    verts, uvs, faces = [], [], []
    for j in range(ny + 1):
        t = j / ny
        w = w_top + (w_bot - w_top) * t
        for i in range(nx + 1):
            u = i / nx
            x = (u - 0.5) * w
            z = z0 + (-1 if not back else 1) * (-curve * (1 - (2 * u - 1) ** 2)) + (flare * t * t) * (1 if back else -1)
            verts.append((x, -length * t * (1 + point * (1 - abs(2 * u - 1))), z))
            uvs.append((u if not back else 1 - u, 1 - t))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            faces.append((a, a + 1, a + nx + 2, a + nx + 1))
    return verts, faces, uvs


def rotate_x(v, ang, about=(0, 0, 0)):
    y, z = v[1] - about[1], v[2] - about[2]
    c, s = math.cos(ang), math.sin(ang)
    return (v[0], about[1] + y * c - z * s, about[2] + y * s + z * c)


def rotate_z(v, ang):
    c, s_ = math.cos(ang), math.sin(ang)
    return (v[0] * c - v[1] * s_, v[0] * s_ + v[1] * c, v[2])


def mirror(fn):
    return [fn(-1), fn(1)]


# ================================================================ THE HERO
rig = empty("rig")
hips = empty("hips", rig, (0, 0.95, 0))
torso = empty("torso", hips, (0, 0.1, 0))

# --- Hips / belt -------------------------------------------------------------
mesh_obj("pelvis", *lathe([(-0.16, 0.17, 0.13, 0, 0, 2.3), (-0.06, 0.205, 0.15, 0, 0, 2.3),
                           (0.06, 0.2, 0.145, 0, 0, 2.3), (0.13, 0.19, 0.14, 0, 0, 2.3)]), hips, "cloth_brown")
mesh_obj("belt", *lathe([(0.05, 0.212, 0.157, 0, 0, 2.4), (0.14, 0.205, 0.152, 0, 0, 2.4)], 20, False, False), hips, "leather", subdiv=1, solid=0.025)
mesh_obj("skirt", *lathe([(0.07, 0.212, 0.158, 0, 0, 2.4), (-0.08, 0.235, 0.18, 0, 0, 2.4), (-0.3, 0.27, 0.215, 0, 0, 2.4)], 20, False, False),
         hips, "cloth_blue", 512, solid=0.015)
mesh_obj("skirt_hem", *lathe([(-0.27, 0.27, 0.215, 0, 0, 2.4), (-0.305, 0.274, 0.219, 0, 0, 2.4)], 20, False, False),
         hips, "gold", 256, solid=0.02)
mesh_obj("buckle", *box((0, 0.095, -0.165), (0.09, 0.075, 0.03)), hips, "gold", 128)
for s in (-1, 1):
    mesh_obj("pouch_%d" % (s + 1), *box((s * 0.17, 0.0, -0.09), (0.08, 0.11, 0.07), 4), hips, "leather", 128)
# Plate faulds (Legs overlay)
mesh_obj("g_Legs_main_faulds", *lathe([(0.06, 0.225, 0.168, 0, 0, 2.4), (-0.04, 0.245, 0.185, 0, 0, 2.4),
                                       (-0.05, 0.235, 0.178, 0, 0, 2.4), (-0.14, 0.26, 0.2, 0, 0, 2.4),
                                       (-0.15, 0.26, 0.2, 0, 0, 2.4), (-0.25, 0.29, 0.228, 0, 0, 2.4)], 20, False, False),
         hips, "plate", 512, solid=0.02)
mesh_obj("g_Legs_trim_faulds", *lathe([(0.04, 0.23, 0.172, 0, 0, 2.4), (0.075, 0.23, 0.172, 0, 0, 2.4)], 20, False, False),
         hips, "gold", 256, solid=0.02)

# --- Torso -----------------------------------------------------------------
# Heroic V-taper: narrow waist, broad chest, heavy shoulders.
TORSO = [(0.0, 0.19, 0.145, 0, 0, 2.3), (0.12, 0.215, 0.155, 0, -0.005, 2.3), (0.26, 0.27, 0.175, 0, -0.012, 2.4),
         (0.38, 0.3, 0.18, 0, -0.012, 2.6), (0.47, 0.29, 0.165, 0, -0.005, 2.8), (0.53, 0.2, 0.13, 0, 0, 2.4),
         (0.56, 0.09, 0.08, 0, 0, 2)]
mesh_obj("torso_tunic", *lathe(TORSO, 20), torso, "cloth_blue", 512)
mesh_obj("neck", *lathe([(0.5, 0.09, 0.085), (0.6, 0.075, 0.072), (0.66, 0.068, 0.066)], 12), torso, "skin", 128)
# Leather harness straps over the tunic
mesh_obj("strap", *lathe([(0.0, 0.025, 0.012), (1.0, 0.025, 0.012)], 6, xf=lambda v: (
    v[0] * 1 + (-0.2 + v[1] * 0.4), 0.06 + v[1] * 0.46, -0.18 + v[2] - (0.03 if 0.2 < v[1] < 0.8 else 0.0))), torso, "leather", 128, subdiv=0)
# Breastplate + tabard (Chest overlay)
mesh_obj("g_Chest_main_breastplate", *lathe([(0.04, 0.205, 0.16, 0, -0.005, 2.4), (0.14, 0.23, 0.172, 0, -0.012, 2.4),
                                             (0.27, 0.29, 0.195, 0, -0.025, 2.5), (0.38, 0.315, 0.195, 0, -0.022, 2.7),
                                             (0.47, 0.3, 0.18, 0, -0.01, 2.8), (0.53, 0.2, 0.14, 0, 0, 2.4)], 20, False, False),
         torso, "plate", 512, solid=0.02)
mesh_obj("g_Chest_trim_keel", *lathe([(0.0, 0.016, 0.012), (1.0, 0.016, 0.012)], 6, xf=lambda v: (
    v[0], 0.08 + v[1] * 0.42, v[2] - 0.17 - 0.055 * math.sin(min(1.0, v[1] * 1.6) * math.pi * 0.5) + max(0.0, v[1] - 0.75) * 0.12)),
    torso, "gold", 128)
mesh_obj("g_Chest_trim_rim", *lathe([(0.03, 0.21, 0.165, 0, -0.005, 2.4), (0.07, 0.212, 0.167, 0, -0.006, 2.4)], 20, False, False),
         torso, "gold", 256, solid=0.02)
mesh_obj("g_Chest_trim_gorget", *lathe([(0.5, 0.12, 0.1), (0.56, 0.105, 0.09), (0.6, 0.09, 0.08)], 16, False, False),
         torso, "gold", 256, solid=0.02)
for back in (False, True):
    v, f, uv = sheet(0.34, 0.38, 0.6, 8, 10, curve=0.035, flare=0.05, z0=(0.2 if back else -0.205), back=back, point=0.12)
    mesh_obj("g_Chest_cloth_tabard_%s" % ("back" if back else "front"), v, f, torso, "tabard", 512, subdiv=1,
             loc=(0, 0.2, 0), uvs=uv, solid=0.012)

# --- Head ------------------------------------------------------------------
head = empty("head", torso, (0, 0.6, 0))
HEAD = [(0.0, 0.035, 0.03, 0, -0.072, 2.2), (0.025, 0.07, 0.06, 0, -0.055, 2.4), (0.065, 0.095, 0.092, 0, -0.03, 2.5),
        (0.115, 0.102, 0.112, 0, -0.012, 2.4), (0.165, 0.105, 0.12, 0, -0.002, 2.3), (0.215, 0.106, 0.122, 0, 0.004, 2.2),
        (0.265, 0.095, 0.112, 0, 0.01, 2.1), (0.305, 0.065, 0.08, 0, 0.014, 2), (0.325, 0.025, 0.03, 0, 0.016, 2)]
mesh_obj("face", *lathe(HEAD, 20), head, "skin", 512)
mesh_obj("nose", *lathe([(0.2, 0.012, 0.01, 0, -0.112), (0.16, 0.017, 0.022, 0, -0.126), (0.128, 0.024, 0.024, 0, -0.126),
                         (0.115, 0.016, 0.014, 0, -0.118)], 10), head, "skin", 128)
mesh_obj("brow", *box((0, 0.205, -0.112), (0.17, 0.028, 0.03), 3), head, "skin", 128)
for s in (-1, 1):
    mesh_obj("ear_%d" % (s + 1), *ball((s * 0.103, 0.165, 0.0), (0.018, 0.038, 0.026), 8, 6), head, "skin", 64)
    e = empty("eyes_%s" % ("l" if s < 0 else "r"), head, (s * 0.042, 0.172, -0.103))
    mesh_obj("eyewhite_%d" % (s + 1), *ball((0, 0, 0), (0.022, 0.012, 0.01), 10, 6), e, "eyewhite", 64)
    mesh_obj("iris_%d" % (s + 1), *ball((0, 0, -0.008), (0.009, 0.009, 0.005), 8, 5), e, "iris", 64, subdiv=0)
    mesh_obj("eyebrow_%d" % (s + 1), *box((s * 0.045, 0.198, -0.124), (0.055, 0.014, 0.014), 3), head, "hair", 64)
# Hair: swept back, collar length. Hidden under a helm.
mesh_obj("hideon_Head_hair", *lathe([(0.345, 0.03, 0.03, 0, 0.01), (0.33, 0.085, 0.1, 0, 0.0), (0.3, 0.115, 0.13, 0, 0.0),
                                     (0.25, 0.118, 0.135, 0, 0.012), (0.19, 0.113, 0.125, 0, 0.035),
                                     (0.12, 0.108, 0.1, 0, 0.055), (0.04, 0.1, 0.075, 0, 0.07), (-0.02, 0.085, 0.05, 0, 0.07)], 20),
         head, "hair", 512)
for i, x0 in enumerate((-0.07, -0.025, 0.02, 0.065)):
    def lock_xf(v, x0=x0, i=i):
        t = v[1]
        bend = 0.07 * math.sin(math.pi * t)
        return (x0 * (1 + 0.2 * t) + v[0], 0.295 + bend + v[2] * 0.6 - t * 0.08 - abs(x0) * 0.6, -0.1 + t * 0.26 + v[2] * 0.4)
    mesh_obj("hideon_Head_lock%d" % i, *lathe([(0.0, 0.03, 0.025), (0.35, 0.042, 0.032), (0.7, 0.036, 0.026), (1.0, 0.008, 0.008)], 8,
                                               xf=lock_xf), head, "hair", 128)
mesh_obj("goatee", *lathe([(-0.025, 0.012, 0.01, 0, -0.07), (0.0, 0.03, 0.022, 0, -0.08), (0.04, 0.04, 0.02, 0, -0.096),
                           (0.07, 0.03, 0.012, 0, -0.1)], 12), head, "hair", 128)
mesh_obj("moustache", *box((0, 0.088, -0.114), (0.075, 0.016, 0.018), 3), head, "hair", 64)
# Helm (Head overlay): open face, cheek guards, nasal, crest.
mesh_obj("g_Head_main_helm", *lathe([(0.41, 0.012, 0.012, 0, 0.0), (0.395, 0.05, 0.06, 0, 0.0), (0.36, 0.1, 0.115, 0, 0.0),
                                     (0.31, 0.128, 0.143, 0, 0.002), (0.25, 0.134, 0.152, 0, 0.004), (0.2, 0.133, 0.15, 0, 0.006),
                                     (0.12, 0.122, 0.1, 0, 0.05), (0.04, 0.118, 0.085, 0, 0.065)], 20, cap_bot=False),
         head, "plate", 512, solid=0.018)
for s_ in (-1, 1):
    mesh_obj("g_Head_main_cheek_%d" % (s_ + 1), *lathe([(0.23, 0.02, 0.07, s_ * 0.124, -0.035, 4), (0.13, 0.018, 0.062, s_ * 0.118, -0.05, 4),
                                                         (0.05, 0.012, 0.035, s_ * 0.1, -0.065, 3)], 10), head, "plate", 128)
mesh_obj("g_Head_main_nasal", *box((0, 0.17, -0.152), (0.025, 0.1, 0.018), 4), head, "plate", 128)
mesh_obj("g_Head_trim_band", *lathe([(0.2, 0.134, 0.152, 0, 0.004), (0.235, 0.136, 0.154, 0, 0.004)], 20, False, False),
         head, "gold", 256, solid=0.016)
mesh_obj("g_Head_trim_crest", *lathe([(0.0, 0.012, 0.06), (1.0, 0.012, 0.06)], 8, xf=lambda v: rotate_x(
    (v[0], 0.37, v[2] * 0.2 + 0.0), (v[1] - 0.5) * 2.2, (0, 0.2, 0.0))), head, "gold", 128)

# --- Arms ------------------------------------------------------------------
for s, side in ((-1, "l"), (1, "r")):
    arm = empty("arm_" + side, torso, (s * 0.37, 0.4, 0))
    mesh_obj("deltoid_" + side, *ball((s * 0.012, -0.01, 0), (0.12, 0.115, 0.115)), arm, "cloth_blue", 256)
    mesh_obj("upperarm_" + side, *lathe([(0.02, 0.1, 0.105), (-0.13, 0.098, 0.102), (-0.3, 0.078, 0.082)], 12), arm, "cloth_blue", 256)
    fore = empty("forearm_" + side, arm, (0, -0.31, 0))
    mesh_obj("elbow_" + side, *ball((0, 0, 0), (0.078, 0.08, 0.08)), fore, "cloth_blue", 128)
    mesh_obj("bracer_" + side, *lathe([(-0.03, 0.084, 0.086, 0, 0, 2.3), (-0.12, 0.09, 0.092, 0, 0, 2.3), (-0.22, 0.078, 0.08, 0, 0, 2.3), (-0.265, 0.085, 0.087, 0, 0, 2.3)], 12), fore, "leather", 256)
    hand = empty("hand_" + side, fore, (0, -0.27, 0))
    mesh_obj("fist_" + side, *lathe([(0.01, 0.052, 0.058, 0, 0, 3), (-0.055, 0.056, 0.072, 0, -0.01, 3),
                                     (-0.11, 0.05, 0.068, 0, -0.006, 3), (-0.135, 0.034, 0.046, 0, 0, 2.5)], 12), hand, "skin", 128)
    mesh_obj("thumb_" + side, *ball((-s * 0.035, -0.045, -0.052), (0.024, 0.04, 0.024), 8, 6), hand, "skin", 64)
    if side == "r":
        empty("grip_r", hand, (0, -0.07, 0))
    # Gauntlets (Hands overlay)
    mesh_obj("g_Hands_main_cuff_" + side, *lathe([(-0.1, 0.094, 0.096), (-0.2, 0.1, 0.102), (-0.285, 0.112, 0.115)], 14, False, False),
             fore, "plate", 256, solid=0.015)
    mesh_obj("g_Hands_main_glove_" + side, *lathe([(0.015, 0.06, 0.065, 0, 0, 3), (-0.055, 0.064, 0.079, 0, -0.01, 3),
                                                  (-0.11, 0.057, 0.075, 0, -0.006, 3), (-0.14, 0.04, 0.052, 0, 0, 2.5)], 12),
             hand, "plate", 128)
    mesh_obj("g_Hands_trim_ring_" + side, *lathe([(-0.265, 0.116, 0.119), (-0.29, 0.116, 0.119)], 14, False, False),
             fore, "gold", 128, solid=0.015)
    # Pauldrons (Shoulders overlay): big layered domes.
    sh = empty("shoulder_" + side, torso, (s * 0.37, 0.43, 0))
    tilt = lambda v, s=s: rotate_z((v[0], v[1], v[2]), -s * 0.42)
    def dome(rx, rz, hgt, cx, cy, n=8):
        rs = []
        for i in range(n + 1):
            a = (i / n) * math.pi * 0.5
            rs.append((cy + math.sin(a) * hgt, max(0.012, rx * math.cos(a)), max(0.012, rz * math.cos(a)), cx, 0.0, 2.2))
        return rs
    mesh_obj("g_Shoulders_main_pauldron_" + side, *lathe(dome(0.21, 0.2, 0.15, s * 0.06, -0.02), 20, cap_bot=False, xf=tilt),
             sh, "plate", 512, solid=0.02)
    mesh_obj("g_Shoulders_main_upper_" + side, *lathe(dome(0.15, 0.14, 0.12, s * 0.045, 0.06), 18, cap_bot=False, xf=tilt),
             sh, "plate", 256, solid=0.018)
    mesh_obj("g_Shoulders_trim_rim_" + side, *lathe([(-0.035, 0.212, 0.202, s * 0.06), (-0.005, 0.222, 0.212, s * 0.06),
                                                     (0.02, 0.212, 0.202, s * 0.06)], 20, False, False, xf=tilt),
             sh, "gold", 256, solid=0.02)
    mesh_obj("g_Shoulders_trim_rim2_" + side, *lathe([(0.045, 0.152, 0.142, s * 0.045), (0.075, 0.156, 0.146, s * 0.045)], 18, False, False, xf=tilt),
             sh, "gold", 256, solid=0.016)
    for k in range(3):
        z = -0.09 + k * 0.09
        mesh_obj("g_Shoulders_trim_spike%d_%s" % (k, side), *lathe([(0, 0.03, 0.03), (0.14 - abs(k - 1) * 0.04, 0.003, 0.003)], 8,
                                                                    xf=lambda v, z=z, s=s: rotate_z((s * 0.05 + v[0] + s * v[1] * 0.3, 0.165 + v[1], z + v[2]), -s * 0.42)),
                 sh, "gold", 64, subdiv=0)

# --- Legs ------------------------------------------------------------------
for s, side in ((-1, "l"), (1, "r")):
    leg = empty("leg_" + side, hips, (s * 0.115, -0.04, 0))
    mesh_obj("thigh_" + side, *lathe([(0.06, 0.115, 0.125), (-0.12, 0.112, 0.12), (-0.3, 0.095, 0.1), (-0.44, 0.078, 0.083)], 12),
             leg, "cloth_brown", 256)
    shin = empty("shin_" + side, leg, (0, -0.43, 0))
    mesh_obj("knee_" + side, *ball((0, 0, -0.005), (0.082, 0.083, 0.084)), shin, "cloth_brown", 128)
    mesh_obj("boot_" + side, *lathe([(0.02, 0.118, 0.122, 0, 0, 2.2), (-0.02, 0.112, 0.118, 0, 0, 2.2), (-0.05, 0.094, 0.098), (-0.18, 0.092, 0.096),
                                     (-0.3, 0.078, 0.082), (-0.4, 0.08, 0.09, 0, -0.005)], 12), shin, "leather", 256)
    mesh_obj("foot_" + side, *lathe([(0.075, 0.058, 0.06, 0, 0, 2.5), (0.035, 0.08, 0.082, 0, -0.035, 3), (-0.07, 0.085, 0.088, 0, -0.04, 3),
                                     (-0.18, 0.075, 0.066, 0, -0.035, 2.6), (-0.225, 0.045, 0.04, 0, -0.03, 2)], 12,
                                    xf=lambda v: (v[0], -0.435 + v[2] * 1.0, v[1])), shin, "leather", 256)
    mesh_obj("sole_" + side, *box((0, -0.482, -0.065), (0.17, 0.018, 0.32), 4), shin, "leather_dark", 128, subdiv=0)
    # Legs overlay: cuisses + knee cops
    mesh_obj("g_Legs_main_cuisse_" + side, *lathe([(-0.06, 0.128, 0.135, 0, -0.008), (-0.2, 0.12, 0.127, 0, -0.01),
                                                   (-0.36, 0.103, 0.11, 0, -0.008)], 14, False, False), leg, "plate", 256, solid=0.015)
    mesh_obj("g_Legs_main_kneecop_" + side, *ball((0, 0.0, -0.058), (0.08, 0.088, 0.06)), shin, "plate", 128)
    mesh_obj("g_Legs_trim_knee_" + side, *ball((0, 0.0, -0.115), (0.024, 0.024, 0.016), 8, 6), shin, "gold", 64)
    # Feet overlay: greaves + sabatons
    mesh_obj("g_Feet_main_greave_" + side, *lathe([(-0.06, 0.106, 0.11, 0, -0.005), (-0.18, 0.104, 0.108, 0, -0.005),
                                                   (-0.33, 0.09, 0.095, 0, -0.003)], 14, False, False), shin, "plate", 256, solid=0.015)
    mesh_obj("g_Feet_main_sabaton_" + side, *lathe([(0.06, 0.066, 0.07, 0, 0, 2.5), (0.035, 0.09, 0.092, 0, -0.035, 3),
                                                    (-0.07, 0.094, 0.096, 0, -0.04, 3), (-0.18, 0.083, 0.074, 0, -0.035, 2.6),
                                                    (-0.232, 0.05, 0.045, 0, -0.03, 2)], 12,
                                                   xf=lambda v: (v[0], -0.43 + v[2] * 1.0, v[1])), shin, "plate", 256)
    mesh_obj("g_Feet_trim_ankle_" + side, *lathe([(-0.33, 0.096, 0.1), (-0.36, 0.096, 0.1)], 14, False, False),
             shin, "gold", 64, solid=0.015)

# --- Cape ------------------------------------------------------------------
cape = empty("cape", torso, (0, 0.5, 0.215))
v, f, uv = sheet(0.42, 0.56, 0.62, 6, 8, curve=-0.05, flare=0.02, back=True)
mesh_obj("cape_top", v, f, cape, "cloth_red", 256, uvs=uv, solid=0.015)
cape_low = empty("cape_low", cape, (0, -0.6, 0.0))
v, f, uv = sheet(0.56, 0.64, 0.55, 6, 8, curve=-0.05, flare=0.03, back=True, z0=0.02)
mesh_obj("cape_bottom", v, f, cape_low, "cloth_red", 256, uvs=uv, solid=0.015)
for s in (-1, 1):
    mesh_obj("clasp_%d" % (s + 1), *ball((s * 0.2, 0.47, -0.12), (0.035, 0.035, 0.02), 10, 6), torso, "gold", 64)

# ================================================================ TOOLS
# Held in grip_r; Godot reparents them. Shaft runs along Y for the staff,
# along -Z for the axe and pick (matches hero.gd).
staff = empty("tool_staff", rig, (2.0, 0, 0))
pts = []
for i in range(12):
    t = i / 11
    pts.append((-0.7 + t * 2.05, 0.034 + 0.008 * math.sin(t * 19), 0.034 + 0.008 * math.cos(t * 13), 0.006 * math.sin(t * 7), 0.0))
mesh_obj("staff_shaft", *lathe(pts, 8), staff, "wood", 256)
mesh_obj("g_Weapon_trim_collar", *lathe([(1.3, 0.05, 0.05), (1.36, 0.06, 0.06), (1.42, 0.045, 0.045)], 10), staff, "gold", 128)
for k in range(3):
    a = k * 2 * math.pi / 3
    mesh_obj("g_Weapon_main_claw%d" % k, *lathe([(0, 0.022, 0.022), (0.12, 0.017, 0.017), (0.24, 0.01, 0.01), (0.3, 0.002, 0.002)], 6,
                                               xf=lambda v, a=a: (
                                                   math.cos(a) * (0.05 + v[1] * 0.25 - (v[1] ** 2) * 1.1) + v[0],
                                                   1.4 + v[1],
                                                   math.sin(a) * (0.05 + v[1] * 0.25 - (v[1] ** 2) * 1.1) + v[2])),
             staff, "plate", 64)
empty("staff_orb", staff, (0, 1.6, 0))
for i, (nm, y) in enumerate((("wrap_a", 0.05), ("wrap_b", 0.35))):
    mesh_obj("staff_" + nm, *lathe([(y, 0.042, 0.042), (y + 0.12, 0.042, 0.042)], 8, False, False), staff, "leather", 64, subdiv=0)

axe = empty("tool_axe", rig, (3.0, 0, 0))
mesh_obj("axe_handle", *lathe([(0.17, 0.03, 0.03), (-0.4, 0.033, 0.033), (-0.9, 0.035, 0.035)], 8,
                              xf=lambda v: (v[0], v[2], v[1])), axe, "wood", 128)
mesh_obj("axe_head", *lathe([(0.0, 0.03, 0.05, 0, 0, 3), (-0.12, 0.022, 0.16, 0, -0.02, 2.5), (-0.24, 0.006, 0.22, 0, -0.035, 2.2)], 10,
                            xf=lambda v: (v[0], v[1] + 0.06, v[2] - 0.8)), axe, "steel", 256)
mesh_obj("axe_cap", *box((0, 0.0, -0.8), (0.07, 0.1, 0.09), 4), axe, "leather", 64)

pick = empty("tool_pick", rig, (4.0, 0, 0))
mesh_obj("pick_handle", *lathe([(0.17, 0.03, 0.03), (-0.9, 0.035, 0.035)], 8, xf=lambda v: (v[0], v[2], v[1])), pick, "wood", 128)
mesh_obj("pick_head", *lathe([(-0.3, 0.004, 0.004), (-0.15, 0.03, 0.035), (0.0, 0.04, 0.045), (0.15, 0.03, 0.035), (0.28, 0.004, 0.004)], 8,
                             xf=lambda v: (v[0], v[1] * 1.0 - (v[1] ** 2) * 0.6 + 0.02, v[2] - 0.84)), pick, "steel", 128)


# ================================================================ PAINTING
def emblem_image():
    """Original crest: a hearth flame inside a rayed sun ring."""
    n = 256
    img = bpy.data.images.new("emblem", n, n, alpha=False)
    px = [0.0] * (n * n * 4)
    for j in range(n):
        for i in range(n):
            x = (i / (n - 1)) * 2 - 1
            y = (j / (n - 1)) * 2 - 1
            r = math.hypot(x, y)
            a = math.atan2(y, x)
            m = 0.0
            if 0.52 < r < 0.62:
                m = 1.0
            ray = abs(((a / (2 * math.pi) * 12) % 1.0) - 0.5) * 2  # 0 at ray centre
            if 0.66 < r < 0.95 and ray < 0.35 * (0.95 - r) / 0.29:
                m = 1.0
            # flame: teardrop pointing up
            fy = (y + 0.42) / 0.85
            if 0 < fy < 1:
                w = 0.32 * math.sin(math.pi * fy ** 0.75) * (1 - fy) ** 0.3
                wob = 0.04 * math.sin(fy * 9)
                if abs(x - wob) < w:
                    m = 1.0
                    inner = 0.15 * math.sin(math.pi * min(1, fy * 1.3) ** 0.8) * (1 - fy)
                    if abs(x - wob) < inner and fy < 0.7:
                        m = 0.55
            k = (j * n + i) * 4
            px[k:k + 4] = [m, m, m, 1.0]
    img.pixels = px
    return img


EMBLEM = emblem_image()


def nodes_for(mat):
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    return nt, nt.nodes, nt.links


def N(nodes, t, **kw):
    n = nodes.new(t)
    for k, v in kw.items():
        if k.startswith("in_"):
            n.inputs[int(k[3:])].default_value = v
        else:
            setattr(n, k, v)
    return n


def mix(nodes, links, a, b, fac, blend="MIX"):
    m = N(nodes, "ShaderNodeMix", data_type="RGBA", blend_type=blend)
    if isinstance(fac, float):
        m.inputs[0].default_value = fac
    else:
        links.new(fac, m.inputs[0])
    for sock, val in ((6, a), (7, b)):
        if isinstance(val, tuple):
            m.inputs[sock].default_value = val
        else:
            links.new(val, m.inputs[sock])
    return m.outputs[2]


def noise(nodes, links, scale, detail=4.0, coord=None, stretch=None):
    n = N(nodes, "ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale
    n.inputs["Detail"].default_value = detail
    tc = N(nodes, "ShaderNodeTexCoord")
    src = tc.outputs["Object"]
    if stretch:
        mp = N(nodes, "ShaderNodeMapping")
        mp.inputs["Scale"].default_value = stretch
        links.new(src, mp.inputs[0])
        src = mp.outputs[0]
    links.new(src, n.inputs["Vector"])
    return n.outputs["Fac"]


def ramp(nodes, links, fac, stops):
    r = N(nodes, "ShaderNodeValToRGB")
    els = r.color_ramp.elements
    lin = lambda c: tuple(x ** 2.2 for x in c) + (1,)
    els[0].position, els[0].color = stops[0][0], lin(stops[0][1])
    els[1].position, els[1].color = stops[-1][0], lin(stops[-1][1])
    for p, c in stops[1:-1]:
        e = els.new(p)
        e.color = lin(c)
    links.new(fac, r.inputs[0])
    return r.outputs[0]


def C(r, g, b):
    return (r, g, b)


PALETTE = {
    "skin": [(0.0, C(0.55, 0.32, 0.24)), (0.5, C(0.86, 0.6, 0.46)), (1.0, C(0.95, 0.74, 0.6))],
    "hair": [(0.0, C(0.1, 0.055, 0.03)), (0.55, C(0.26, 0.15, 0.08)), (1.0, C(0.45, 0.3, 0.16))],
    "cloth_blue": [(0.0, C(0.06, 0.1, 0.28)), (0.6, C(0.14, 0.24, 0.55)), (1.0, C(0.24, 0.36, 0.7))],
    "cloth_brown": [(0.0, C(0.16, 0.11, 0.07)), (0.6, C(0.32, 0.23, 0.15)), (1.0, C(0.42, 0.32, 0.22))],
    "cloth_red": [(0.0, C(0.28, 0.03, 0.03)), (0.6, C(0.58, 0.09, 0.07)), (1.0, C(0.72, 0.2, 0.12))],
    "tabard": [(0.0, C(0.62, 0.6, 0.56)), (0.6, C(0.88, 0.86, 0.8)), (1.0, C(0.97, 0.96, 0.92))],
    "leather": [(0.0, C(0.14, 0.07, 0.03)), (0.55, C(0.36, 0.2, 0.09)), (1.0, C(0.52, 0.33, 0.16))],
    "leather_dark": [(0.0, C(0.07, 0.04, 0.02)), (1.0, C(0.2, 0.12, 0.06))],
    "plate": [(0.0, C(0.42, 0.43, 0.46)), (0.55, C(0.76, 0.77, 0.8)), (1.0, C(0.95, 0.96, 0.98))],
    "steel": [(0.0, C(0.3, 0.32, 0.35)), (0.6, C(0.62, 0.64, 0.68)), (1.0, C(0.86, 0.88, 0.9))],
    "gold": [(0.0, C(0.45, 0.26, 0.06)), (0.55, C(0.86, 0.62, 0.22)), (1.0, C(1.0, 0.88, 0.5))],
    "wood": [(0.0, C(0.18, 0.1, 0.05)), (0.6, C(0.38, 0.23, 0.12)), (1.0, C(0.5, 0.34, 0.18))],
    "eyewhite": [(0.0, C(0.8, 0.78, 0.74)), (1.0, C(0.96, 0.95, 0.92))],
    "iris": [(0.0, C(0.05, 0.08, 0.12)), (1.0, C(0.18, 0.3, 0.42))],
}
FINAL = {  # roughness, metallic for the exported material
    "plate": (0.42, 0.3), "steel": (0.4, 0.35), "gold": (0.38, 0.4), "eyewhite": (0.3, 0.0), "iris": (0.2, 0.0),
}


def paint_material(name, kind, has_uv):
    mat = bpy.data.materials.new(name)
    nt, nodes, links = nodes_for(mat)
    # Pattern value in 0..1 that drives the palette ramp.
    if kind in ("cloth_blue", "cloth_brown", "cloth_red", "tabard"):
        base = noise(nodes, links, 6.0, 3.0)
        weave = N(nodes, "ShaderNodeTexWave", wave_type="BANDS")
        weave.inputs["Scale"].default_value = 160.0
        weave.inputs["Distortion"].default_value = 2.0
        tc = N(nodes, "ShaderNodeTexCoord")
        links.new(tc.outputs["Object"], weave.inputs["Vector"])
        val = mix(nodes, links, base, weave.outputs["Fac"], 0.08)
    elif kind == "hair":
        strands = noise(nodes, links, 3.0, 6.0, stretch=(30.0, 30.0, 2.0))
        val = mix(nodes, links, strands, noise(nodes, links, 12.0), 0.25)
    elif kind in ("plate", "steel"):
        streak = noise(nodes, links, 4.0, 6.0, stretch=(1.0, 1.0, 14.0))
        scratch = noise(nodes, links, 40.0, 2.0)
        val = mix(nodes, links, streak, scratch, 0.15)
    elif kind == "wood":
        w = N(nodes, "ShaderNodeTexWave", wave_type="RINGS")
        w.inputs["Scale"].default_value = 3.0
        w.inputs["Distortion"].default_value = 8.0
        tc = N(nodes, "ShaderNodeTexCoord")
        mp = N(nodes, "ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (8, 8, 0.6)
        links.new(tc.outputs["Object"], mp.inputs[0])
        links.new(mp.outputs[0], w.inputs["Vector"])
        val = mix(nodes, links, noise(nodes, links, 12.0), w.outputs["Fac"], 0.5)
    else:
        val = noise(nodes, links, 9.0 if kind != "skin" else 5.0, 5.0)
    col = ramp(nodes, links, val, PALETTE[kind])
    # Tabard: blend in the gold crest via the panel's own UVs.
    if kind == "tabard" and has_uv:
        tc = N(nodes, "ShaderNodeTexCoord")
        mp = N(nodes, "ShaderNodeMapping")
        mp.inputs["Location"].default_value = (-0.32, -0.42, 0)
        mp.inputs["Scale"].default_value = (1.65, 2.6, 1)
        links.new(tc.outputs["UV"], mp.inputs[0])
        im = N(nodes, "ShaderNodeTexImage", image=EMBLEM, extension="CLIP")
        links.new(mp.outputs[0], im.inputs[0])
        gold = ramp(nodes, links, noise(nodes, links, 30.0), PALETTE["gold"])
        col = mix(nodes, links, col, gold, im.outputs[0])
        # coloured border stripes
        sep = N(nodes, "ShaderNodeSeparateXYZ")
        links.new(tc.outputs["UV"], sep.inputs[0])
        edge = N(nodes, "ShaderNodeMath", operation="PINGPONG")
        links.new(sep.outputs[0], edge.inputs[0])
        edge.inputs[1].default_value = 0.5
        band = N(nodes, "ShaderNodeMath", operation="LESS_THAN")
        links.new(edge.outputs[0], band.inputs[0])
        band.inputs[1].default_value = 0.08
        col = mix(nodes, links, col, (0.55, 0.42, 0.2, 1), band.outputs[0])
        bot = N(nodes, "ShaderNodeMath", operation="LESS_THAN")
        links.new(sep.outputs[1], bot.inputs[0])
        bot.inputs[1].default_value = 0.07
        col = mix(nodes, links, col, (0.55, 0.42, 0.2, 1), bot.outputs[0])
    # Skin: rosy cheeks/nose and darker stubble around the jaw.
    if kind == "skin":
        geo = N(nodes, "ShaderNodeNewGeometry")
        sep = N(nodes, "ShaderNodeSeparateXYZ")
        links.new(geo.outputs["Position"], sep.inputs[0])
    # --- hand-painted lighting: cavities dark, edges bright, top lit ---
    ao = N(nodes, "ShaderNodeAmbientOcclusion", samples=16)
    ao.inputs["Distance"].default_value = 0.2
    ao_m = N(nodes, "ShaderNodeMapRange")
    ao_m.inputs["To Min"].default_value = 0.22
    links.new(ao.outputs["AO"], ao_m.inputs[0])
    col = mix(nodes, links, col, (0, 0, 0, 1), 0.0)  # passthrough to socket
    mul = N(nodes, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    mul.inputs[0].default_value = 1.0
    links.new(col, mul.inputs[6])
    links.new(ao_m.outputs[0], mul.inputs[7])
    col = mul.outputs[2]
    bev = N(nodes, "ShaderNodeBevel", samples=8)
    bev.inputs["Radius"].default_value = 0.02
    geo = N(nodes, "ShaderNodeNewGeometry")
    dot = N(nodes, "ShaderNodeVectorMath", operation="DOT_PRODUCT")
    links.new(bev.outputs[0], dot.inputs[0])
    links.new(geo.outputs["Normal"], dot.inputs[1])
    edge = N(nodes, "ShaderNodeMapRange")
    edge.inputs["From Min"].default_value = 1.0
    edge.inputs["From Max"].default_value = 0.9
    links.new(dot.outputs["Value"], edge.inputs[0])
    shiny = 0.7 if kind in ("plate", "steel", "gold") else 0.25
    col = mix(nodes, links, col, (1.0, 0.97, 0.88, 1), edge.outputs[0], "SCREEN") if False else \
        _edge(nodes, links, col, edge.outputs[0], shiny)
    curv = N(nodes, "ShaderNodeMapRange")
    curv.inputs["From Min"].default_value = 0.47
    curv.inputs["From Max"].default_value = 0.56
    links.new(geo.outputs["Pointiness"], curv.inputs[0])
    cm = N(nodes, "ShaderNodeMapRange")
    cm.inputs["To Min"].default_value = 0.7
    cm.inputs["To Max"].default_value = 1.25 if kind in ("plate", "steel", "gold") else 1.12
    links.new(curv.outputs[0], cm.inputs[0])
    mulc = N(nodes, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    mulc.inputs[0].default_value = 1.0
    links.new(col, mulc.inputs[6])
    links.new(cm.outputs[0], mulc.inputs[7])
    col = mulc.outputs[2]
    # top-down light: world up = Blender Z
    sep = N(nodes, "ShaderNodeSeparateXYZ")
    links.new(geo.outputs["Normal"], sep.inputs[0])
    up = N(nodes, "ShaderNodeMapRange")
    up.inputs["From Min"].default_value = -1.0
    up.inputs["To Min"].default_value = 0.5
    up.inputs["To Max"].default_value = 1.2
    links.new(sep.outputs[2], up.inputs[0])
    mul2 = N(nodes, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    mul2.inputs[0].default_value = 1.0
    links.new(col, mul2.inputs[6])
    links.new(up.outputs[0], mul2.inputs[7])
    em = N(nodes, "ShaderNodeEmission")
    links.new(mul2.outputs[2], em.inputs[0])
    out = N(nodes, "ShaderNodeOutputMaterial")
    links.new(em.outputs[0], out.inputs[0])
    return mat


def _edge(nodes, links, col, fac, amount):
    scaled = N(nodes, "ShaderNodeMath", operation="MULTIPLY")
    links.new(fac, scaled.inputs[0])
    scaled.inputs[1].default_value = amount
    return mix(nodes, links, col, (1.0, 0.96, 0.85, 1), scaled.outputs[0], "SCREEN")


# ---------------------------------------------------------------- bake
def bake_all():
    tex_dir = os.path.join("/tmp", "hero_tex")
    os.makedirs(tex_dir, exist_ok=True)
    overlays = [o for o, *_ in OBJS if o.name.startswith("g_")]
    for phase in ("base", "overlay"):
        for o in overlays:
            o.hide_render = phase == "base"
        for o, kind, size, has_uv in OBJS:
            if (phase == "overlay") != o.name.startswith("g_"):
                continue
            bpy.ops.object.select_all(action="DESELECT")
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            # apply modifiers so the bake and export match
            for m in list(o.modifiers):
                bpy.ops.object.modifier_apply(modifier=m.name)
            if not has_uv:
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.02)
                bpy.ops.object.mode_set(mode="OBJECT")
            elif not o.data.uv_layers:
                pass
            mat = paint_material("paint_" + o.name, kind, has_uv)
            o.data.materials.clear()
            o.data.materials.append(mat)
            img = bpy.data.images.new("tex_" + o.name, size, size)
            node = mat.node_tree.nodes.new("ShaderNodeTexImage")
            node.image = img
            mat.node_tree.nodes.active = node
            bpy.ops.object.bake(type="EMIT", margin=6)
            img.filepath_raw = os.path.join(tex_dir, o.name + ".png")
            img.file_format = "PNG"
            img.save()
            # final exported material
            fm = bpy.data.materials.new("m_" + o.name)
            nt, nodes, links = nodes_for(fm)
            bsdf = N(nodes, "ShaderNodeBsdfPrincipled")
            it = N(nodes, "ShaderNodeTexImage", image=img)
            links.new(it.outputs[0], bsdf.inputs["Base Color"])
            rough, metal = FINAL.get(kind, (0.85, 0.0))
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metal
            out = N(nodes, "ShaderNodeOutputMaterial")
            links.new(bsdf.outputs[0], out.inputs[0])
            o.data.materials.clear()
            o.data.materials.append(fm)
            print("baked", o.name, flush=True)
    for o in overlays:
        o.hide_render = False


bake_all()
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True,
                          export_image_format="JPEG", export_jpeg_quality=88, use_selection=False)
print("WROTE", OUT)
