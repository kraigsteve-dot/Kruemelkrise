"""Kleiner Modell-Baukasten für KRÜMELKRISE.

Modelle werden aus Godot-Grundformen (Box, Zylinder, Kugel, Kapsel, Torus, Prisma)
zusammengesetzt. Daraus entstehen
  1) eine Godot-Szene (.tscn) mit einem MeshInstance3D pro Teil und
  2) ein Vorschaubild (PNG), damit man Formen ohne Godot prüfen kann.

Wichtig: Godot speichert Transform3D in .tscn zeilenweise (basis.rows).
"""
import math
import numpy as np

# ---------------------------------------------------------------------------
# Mathe
# ---------------------------------------------------------------------------

def rot_matrix(deg):
    """Euler-Winkel in Grad, Godot-Reihenfolge YXZ: R = Ry * Rx * Rz."""
    x, y, z = (math.radians(a) for a in deg)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Ry @ Rx @ Rz


def basis(rot=(0, 0, 0), scale=(1, 1, 1)):
    return rot_matrix(rot) @ np.diag(scale)


def fmt(v):
    v = float(v)
    if abs(v) < 1e-6:
        v = 0.0
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return s if s not in ("-0", "") else "0"


def transform_str(B, pos):
    rows = [fmt(B[r][c]) for r in range(3) for c in range(3)]
    return "Transform3D(" + ", ".join(rows + [fmt(p) for p in pos]) + ")"


# ---------------------------------------------------------------------------
# Teile
# ---------------------------------------------------------------------------

class Part:
    def __init__(self, kind, params, color, pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1),
                 group=None, emission=None, metal=0.0, rough=0.8, name=None):
        self.kind, self.params, self.color = kind, params, color
        self.pos, self.rot, self.scale = pos, rot, scale
        self.group, self.emission, self.metal, self.rough, self.name = group, emission, metal, rough, name


def box(size, color, **kw):
    return Part("box", {"size": size}, color, **kw)


def cyl(r_top, r_bot, h, color, seg=12, **kw):
    return Part("cyl", {"top": r_top, "bot": r_bot, "h": h, "seg": seg}, color, **kw)


def sphere(r, color, seg=10, rings=6, **kw):
    return Part("sphere", {"r": r, "seg": seg, "rings": rings}, color, **kw)


def capsule(r, h, color, seg=10, **kw):
    return Part("capsule", {"r": r, "h": h, "seg": seg}, color, **kw)


def torus(inner, outer, color, rings=16, ring_seg=8, **kw):
    return Part("torus", {"inner": inner, "outer": outer, "rings": rings, "ring_seg": ring_seg}, color, **kw)


def prism(size, color, ltr=0.5, **kw):
    return Part("prism", {"size": size, "ltr": ltr}, color, **kw)


class Model:
    """groups: Name -> (pos, rot, spin_axis or None). Teile mit group=Name hängen darunter."""

    def __init__(self, name, parts, groups=None, note=""):
        self.name, self.parts, self.groups, self.note = name, parts, groups or {}, note


# ---------------------------------------------------------------------------
# Godot-Szene schreiben
# ---------------------------------------------------------------------------

def _mesh_resource(part, rid):
    p = part.params
    if part.kind == "box":
        return f'[sub_resource type="BoxMesh" id="{rid}"]\nsize = Vector3({fmt(p["size"][0])}, {fmt(p["size"][1])}, {fmt(p["size"][2])})\n'
    if part.kind == "cyl":
        return (f'[sub_resource type="CylinderMesh" id="{rid}"]\ntop_radius = {fmt(p["top"])}\nbottom_radius = {fmt(p["bot"])}\n'
                f'height = {fmt(p["h"])}\nradial_segments = {p["seg"]}\nrings = 0\n')
    if part.kind == "sphere":
        return (f'[sub_resource type="SphereMesh" id="{rid}"]\nradius = {fmt(p["r"])}\nheight = {fmt(p["r"] * 2)}\n'
                f'radial_segments = {p["seg"]}\nrings = {p["rings"]}\n')
    if part.kind == "capsule":
        return (f'[sub_resource type="CapsuleMesh" id="{rid}"]\nradius = {fmt(p["r"])}\nheight = {fmt(p["h"])}\n'
                f'radial_segments = {p["seg"]}\nrings = 2\n')
    if part.kind == "torus":
        return (f'[sub_resource type="TorusMesh" id="{rid}"]\ninner_radius = {fmt(p["inner"])}\nouter_radius = {fmt(p["outer"])}\n'
                f'rings = {p["rings"]}\nring_segments = {p["ring_seg"]}\n')
    if part.kind == "prism":
        return (f'[sub_resource type="PrismMesh" id="{rid}"]\nleft_to_right = {fmt(p["ltr"])}\n'
                f'size = Vector3({fmt(p["size"][0])}, {fmt(p["size"][1])}, {fmt(p["size"][2])})\n')
    raise ValueError(part.kind)


def _material_key(part):
    return (tuple(round(c, 3) for c in part.color), part.emission and tuple(part.emission), part.metal, part.rough)


def write_tscn(model, path, script_res=None):
    subs, mats, mat_ids = [], [], {}
    for part in model.parts:
        key = _material_key(part)
        if key not in mat_ids:
            mid = f"Mat_{len(mat_ids)}"
            mat_ids[key] = mid
            r, g, b = part.color
            m = (f'[sub_resource type="StandardMaterial3D" id="{mid}"]\nalbedo_color = Color({fmt(r)}, {fmt(g)}, {fmt(b)}, 1)\n'
                 f'metallic = {fmt(part.metal)}\nroughness = {fmt(part.rough)}\n')
            if part.emission:
                er, eg, eb, energy = part.emission
                m += f'emission_enabled = true\nemission = Color({fmt(er)}, {fmt(eg)}, {fmt(eb)}, 1)\nemission_energy_multiplier = {fmt(energy)}\n'
            mats.append(m)
    for i, part in enumerate(model.parts):
        subs.append(_mesh_resource(part, f"Mesh_{i}"))

    ext = []
    if script_res:
        ext.append(f'[ext_resource type="Script" path="{script_res}" id="1_script"]\n')
    load_steps = len(ext) + len(mats) + len(subs) + 1
    out = [f"[gd_scene load_steps={load_steps} format=3]\n"] + ext + mats + subs
    root = f'[node name="{model.name}" type="Node3D"]\n'
    if script_res:
        root += 'script = ExtResource("1_script")\n'
    out.append(root)
    for gname, (gpos, grot, spin) in model.groups.items():
        node = f'[node name="{gname}" type="Node3D" parent="." groups=["spin"]]\n' if spin else f'[node name="{gname}" type="Node3D" parent="."]\n'
        node += f"transform = {transform_str(basis(grot), gpos)}\n"
        if spin:
            node += f'metadata/spin_axis = Vector3({fmt(spin[0])}, {fmt(spin[1])}, {fmt(spin[2])})\n'
        out.append(node)
    for i, part in enumerate(model.parts):
        parent = part.group if part.group else "."
        name = part.name or f"Part{i}"
        out.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\n'
                   f"transform = {transform_str(basis(part.rot, part.scale), part.pos)}\n"
                   f'mesh = SubResource("Mesh_{i}")\n'
                   f'surface_material_override/0 = SubResource("{mat_ids[_material_key(part)]}")\n')
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out))


# ---------------------------------------------------------------------------
# Vorschau-Geometrie (Dreiecke, wie Godot die Grundformen aufbaut)
# ---------------------------------------------------------------------------

def _tri_box(p):
    sx, sy, sz = (s / 2 for s in p["size"])
    v = np.array([[x, y, z] for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)])
    quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return [np.array([v[a], v[b], v[c], v[d]]) for a, b, c, d in quads]


def _ring(r, y, seg):
    return [np.array([r * math.sin(2 * math.pi * i / seg), y, r * math.cos(2 * math.pi * i / seg)]) for i in range(seg)]


def _tri_cyl(p):
    seg, h = p["seg"], p["h"]
    top, bot = _ring(p["top"], h / 2, seg), _ring(p["bot"], -h / 2, seg)
    faces = [np.array([bot[i], bot[(i + 1) % seg], top[(i + 1) % seg], top[i]]) for i in range(seg)]
    if p["top"] > 0:
        faces.append(np.array(top))
    if p["bot"] > 0:
        faces.append(np.array(bot[::-1]))
    return faces


def _tri_sphere(p, extra_h=0.0):
    seg, rings, r = p["seg"], max(p.get("rings", 6), 2), p["r"]
    faces = []
    for j in range(rings):
        a0, a1 = math.pi * j / rings, math.pi * (j + 1) / rings
        y0, y1 = r * math.cos(a0), r * math.cos(a1)
        r0, r1 = r * math.sin(a0), r * math.sin(a1)
        off0 = extra_h / 2 if y0 >= 0 else -extra_h / 2
        off1 = extra_h / 2 if y1 >= 0 else -extra_h / 2
        ring0, ring1 = _ring(r0, y0 + off0, seg), _ring(r1, y1 + off1, seg)
        for i in range(seg):
            faces.append(np.array([ring0[i], ring0[(i + 1) % seg], ring1[(i + 1) % seg], ring1[i]]))
    return faces


def _tri_capsule(p):
    r, h = p["r"], p["h"]
    faces = _tri_sphere({"r": r, "seg": p["seg"], "rings": 6}, extra_h=max(0.0, h - 2 * r))
    return faces


def _tri_torus(p):
    R = (p["inner"] + p["outer"]) / 2
    rr = (p["outer"] - p["inner"]) / 2
    n, m = p["rings"], p["ring_seg"]
    def pt(i, j):
        u, v = 2 * math.pi * i / n, 2 * math.pi * j / m
        return np.array([(R + rr * math.cos(v)) * math.sin(u), rr * math.sin(v), (R + rr * math.cos(v)) * math.cos(u)])
    return [np.array([pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]) for i in range(n) for j in range(m)]


def _tri_prism(p):
    sx, sy, sz = p["size"]
    ax = -sx / 2 + p["ltr"] * sx
    a, b, c = np.array([-sx / 2, -sy / 2]), np.array([sx / 2, -sy / 2]), np.array([ax, sy / 2])
    def v(pt, z):
        return np.array([pt[0], pt[1], z])
    f, bk = sz / 2, -sz / 2
    return [np.array([v(a, f), v(b, f), v(c, f)]), np.array([v(a, bk), v(c, bk), v(b, bk)]),
            np.array([v(a, f), v(a, bk), v(b, bk), v(b, f)]), np.array([v(b, f), v(b, bk), v(c, bk), v(c, f)]),
            np.array([v(c, f), v(c, bk), v(a, bk), v(a, f)])]


GEOM = {"box": _tri_box, "cyl": _tri_cyl, "sphere": _tri_sphere, "capsule": _tri_capsule, "torus": _tri_torus, "prism": _tri_prism}


def world_faces(model):
    out = []
    for part in model.parts:
        B = basis(part.rot, part.scale)
        pos = np.array(part.pos, float)
        if part.group:
            gpos, grot, _ = model.groups[part.group]
            GB = basis(grot)
            B = GB @ B
            pos = GB @ pos + np.array(gpos, float)
        for face in GEOM[part.kind](part.params):
            out.append(((face @ B.T) + pos, part.color, part.emission))
    return out


def render(models, path, cols=5, cell=2.6, view=(25, -50), titles=True):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from mpl_toolkits.mplot3d.art3d import Poly3DCollection

    rows = math.ceil(len(models) / cols)
    fig = plt.figure(figsize=(cols * cell, rows * cell), facecolor="#2b2b30")
    light = np.array([0.4, 0.8, 0.5])
    light /= np.linalg.norm(light)
    for idx, model in enumerate(models):
        ax = fig.add_subplot(rows, cols, idx + 1, projection="3d")
        ax.set_facecolor("#2b2b30")
        faces = world_faces(model)
        # Godot: Y oben -> matplotlib: Z oben. Achsen umsortieren (x, -z, y).
        polys, colors = [], []
        for f, col, emi in faces:
            pts = np.column_stack([f[:, 0], -f[:, 2], f[:, 1]])
            n = np.cross(f[1] - f[0], f[2] - f[0])
            if np.linalg.norm(n) < 1e-12 and len(f) > 3:
                n = np.cross(f[2] - f[0], f[3] - f[0])
            n = n / (np.linalg.norm(n) + 1e-12)
            shade = 0.45 + 0.55 * max(0.0, float(n @ light))
            c = np.clip(np.array(col) * shade, 0, 1) if not emi else np.clip(np.array(emi[:3]), 0, 1)
            polys.append(pts)
            colors.append(c)
        pc = Poly3DCollection(polys, facecolors=colors, edgecolors=(0, 0, 0, 0.15), linewidths=0.2)
        ax.add_collection3d(pc)
        allp = np.vstack(polys)
        mn, mx = allp.min(0), allp.max(0)
        c = (mn + mx) / 2
        r = (mx - mn).max() / 2 * 1.05
        ax.set_xlim(c[0] - r, c[0] + r); ax.set_ylim(c[1] - r, c[1] + r); ax.set_zlim(c[2] - r, c[2] + r)
        ax.set_box_aspect((1, 1, 1))
        ax.view_init(*view)
        ax.set_axis_off()
        if titles:
            ax.set_title(model.note or model.name, color="white", fontsize=9)
    plt.subplots_adjust(wspace=0, hspace=0.15, left=0, right=1, top=0.95, bottom=0)
    fig.savefig(path, dpi=80, facecolor=fig.get_facecolor())
    plt.close(fig)
