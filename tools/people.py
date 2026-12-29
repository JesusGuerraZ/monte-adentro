"""Cuerpos, caras, ropa y pelo a partir de recursos CC0 de MakeHuman, adaptados al esqueleto del juego.
Uso: python people.py <makehuman/data> <carpeta con los paquetes extraídos>. Ver CREDITOS.md para descargarlos."""
import sys, os, glob, json, struct, numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
D, X = sys.argv[1], sys.argv[2]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "gente")
SYS = X + "/makehuman_system_assets/"; A40 = np.radians(40)

# ---------- malla base ----------
def obj(path):
    v, t, f, g = [], [], [], ""
    for l in open(path, errors="replace"):
        p = l.split()
        if not p: continue
        if p[0] == "v": v.append([float(x) for x in p[1:4]])
        elif p[0] == "vt": t.append([float(x) for x in p[1:3]])
        elif p[0] == "g": g = p[1] if len(p) > 1 else ""
        elif p[0] == "f":
            if g.startswith(("helper", "joint")): continue
            q = [[int(k or 1) - 1 for k in (a.split("/") + ["1"])[:2]] for a in p[1:]]
            for i in range(1, len(q) - 1): f.append([q[0], q[i], q[i + 1]])
    return np.array(v), np.array(t or [[0, 0]]), np.array(f)
BV, BT, BF = obj(D + "/3dobjs/base.obj")
def target(n):
    d = np.zeros_like(BV)
    for l in open(D + "/targets/" + n + ".target"):
        p = l.split()
        if p and p[0] != "#": d[int(p[0])] = [float(x) for x in p[1:4]]
    return d
RIG = json.load(open(D + "/rigs/default.mhskel")); WG = json.load(open(D + "/rigs/default_weights.mhw"))["weights"]
W = np.zeros((len(BV), len(WG))); WN = list(WG)
for k, n in enumerate(WN):
    for i, w in WG[n]: W[i, k] = w
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
def joint(v, bone, end="head"): return v[RIG["joints"][RIG["bones"][bone][end]]].mean(0)

BONES = ["pelvis", "chest", "head", "ual", "fal", "uar", "far", "thl", "shl", "ftl", "thr", "shr", "ftr"]
def group(n):
    s = n[-1].lower() if n[-2:] in (".L", ".R") else ""
    for a, b in (("upperarm", "ua"), ("lowerarm", "fa"), ("wrist", "fa"), ("metacarpal", "fa"), ("finger", "fa"), ("upperleg", "th"), ("lowerleg", "sh"), ("foot", "ft"), ("toe", "ft")):
        if n.startswith(a): return b + s
    if n.startswith(("root", "spine05", "spine04", "pelvis")): return "pelvis"
    return "chest" if n.startswith(("spine", "clavicle", "shoulder", "breast", "neck01")) else "head"
G = np.zeros((len(BV), 13))
for k, n in enumerate(WN): G[:, BONES.index(group(n))] += W[:, k]

def align(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); c = a @ b; v = np.cross(a, b); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)
def axis_rot(ax, t):
    ax = ax / np.linalg.norm(ax); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K

class Body:
    """Cuerpo con proporciones propias y la función que lo lleva a la pose del juego."""
    def __init__(s, sex, mus):
        g = "male" if sex == "m" else "female"
        s.v = BV + target(f"macrodetails/universal-{g}-young-{mus}muscle-averageweight") + sum(target(f"macrodetails/{e}-{g}-young") * w for e, w in (("caucasian", .4), ("african", .25), ("asian", .35)))
        s.sex = sex; v = s.v; J = lambda b, e="head": joint(v, b, e)
        s.hip = J("upperleg01.L"); s.sh = J("upperarm01.L"); s.eye = J("eye.L"); s.foot = v[:13380, 1].min(); s.k = .1 * (1.0 if sex == "m" else 1.03)
        s.chin = v[:13380][(np.abs(v[:13380, 0]) < .1) & (G[:13380, 2] > .9), 1].min()
    def pose(s, v, w163, w13):
        """v: puntos en espacio MakeHuman con sus pesos. Devuelve puntos en el espacio del juego."""
        J = lambda b, e="head": joint(s.v, b, e); v = v.copy()
        # 1) dedos cerrados sobre la empuñadura
        out = v.copy(); 
        for sd in "LR":
            kn = J("finger2-1." + sd) - J("finger5-1." + sd); 
            for f in range(1, 6):
                M = np.eye(3); t = np.zeros(3)
                for j in (1, 2, 3):
                    b = f"finger{f}-{j}.{sd}"; p = J(b); sg = 1 if sd == "L" else -1
                    ang = (.75, 1.15, .7)[j - 1] if f > 1 else (.25, .35, .4)[j - 1]
                    ax = kn if f > 1 else kn * .4 + np.array([0, 1., 0]) * np.linalg.norm(kn) * .8
                    R = axis_rot(ax, sg * ang * (1 if f > 1 else -1)); t = M @ (p - R @ p) + t; M = M @ R; k = WN.index(b)
                    q = v @ M.T + t; out += w163[:, k:k + 1] * (q - v)
        v = out
        # 2) cada tramo a la medida del esqueleto del juego
        k = s.k; H = 1.7155 + (s.chin - s.eye[1]) * k
        ys = [s.hip[1], s.sh[1], s.chin, s.chin + 10]; yt = [.90, 1.475, H, H + 10 * k]; hz = (1.49 - 1.49, 0)
        def trunk(p):
            y = np.interp(p[:, 1], ys, yt); y = np.where(p[:, 1] < ys[0], yt[0] + (p[:, 1] - ys[0]) * k, y); r = np.stack([p[:, 0] * k, y, p[:, 2] * k], 1)
            zt = np.interp(p[:, 1], ys[:3], [-s.hip[2] * k, -s.sh[2] * k - .004, .068 - s.eye[2] * k]); r[:, 2] += zt; return r
        def seg(p, a, b, a2, b2):
            u = (b - a) / np.linalg.norm(b - a); u2 = (b2 - a2) / np.linalg.norm(b2 - a2); R = align(u, u2); q = p - a; ax = q @ u; rad = q - ax[:, None] * u
            return a2 + (rad * k) @ R.T + (ax * np.linalg.norm(b2 - a2) / np.linalg.norm(b - a))[:, None] * u2
        T = [None] * 13; T[0] = T[1] = T[2] = trunk(v)
        for i, sd in enumerate("LR"):
            sg = 1 if sd == "L" else -1; u = np.array([sg * np.sin(A40), -np.cos(A40), 0]); S = np.array([sg * .195, 1.50, 0]); E = S + u * .29; Hn = S + u * .53
            T[3 + 2 * i] = seg(v, J("upperarm01." + sd), J("lowerarm01." + sd), S, E)
            fa = seg(v, J("lowerarm01." + sd), J("wrist." + sd), E, Hn); T[4 + 2 * i] = fa
            hp, kn, an = np.array([sg * .1, .90, 0]), np.array([sg * .1, .49, 0]), np.array([sg * .1, .08, -.01])
            T[7 + 3 * i] = seg(v, J("upperleg01." + sd), J("lowerleg01." + sd), hp, kn); T[8 + 3 * i] = seg(v, J("lowerleg01." + sd), J("foot." + sd), kn, an)
            f = (v - J("foot." + sd)) * k + an; f[:, 1] = (v[:, 1] - s.foot) * k * (.08 / ((J("foot." + sd)[1] - s.foot) * k)); T[9 + 3 * i] = f
        # la mano no se estira con el antebrazo: conserva su escala desde la muñeca
        r = sum(w13[:, i:i + 1] * T[i] for i in range(13))
        return r

def normals(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3): np.add.at(n, f[:, i], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

def save(name, v, n, uv, w13, f, col=None):
    """f: (k,3,2) índices de vértice y de textura."""
    pair, inv = np.unique(f.reshape(-1, 2), axis=0, return_inverse=True); ix = inv.reshape(-1, 3)[:, ::-1]     # Godot: cara frontal horaria
    vi, ti = pair[:, 0], pair[:, 1]; b = np.argsort(-w13, 1)[:, :4]; w = np.take_along_axis(w13, b, 1); w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
    N = len(vi); c = np.full((N, 4), 255, np.uint8) if col is None else col[vi]
    os.makedirs(OUT, exist_ok=True)
    with open(f"{OUT}/{name}.msh", "wb") as o:
        o.write(struct.pack("<III", N, len(ix), 3)); p = v[vi]
        t = uv[ti] * [1, -1] + [0, 1]
        for a, d in ((p, "<f4"), (n[vi], "<f4"), (c, "u1"), (p[:, :2], "<f4"), (np.stack([p[:, 2], np.zeros(N)], 1), "<f4"), (ix, "<i4"), (b[vi], "<i4"), (w[vi], "<f4"), (t, "<f4")): o.write(np.ascontiguousarray(a).astype(d).tobytes())
    print(name, N, len(ix), flush=True)

# ---------- ropa y pelo (mhclo) ----------
class Clo:
    def __init__(s, path):
        s.dir = os.path.dirname(path); s.ref = []; s.sc = {}; s.hide = set(); mode = ""
        for l in open(path, errors="replace"):
            p = l.split()
            if not p or p[0][0] == "#": continue
            if p[0] == "obj_file": s.v, s.t, s.f = obj(s.dir + "/" + " ".join(p[1:]))
            elif p[0] in ("x_scale", "y_scale", "z_scale"): s.sc[p[0][0]] = (int(p[1]), int(p[2]), float(p[3]))
            elif p[0] == "verts": mode = "v"
            elif p[0] == "delete_verts": mode = "d"
            elif mode == "v":
                try: q = [float(x) for x in p]
                except ValueError: continue
                s.ref.append(q if len(q) > 5 else [q[0], q[0], q[0], 1, 0, 0, 0, 0, 0])
            elif mode == "d":
                i = 0
                while i < len(p):
                    if i + 2 < len(p) and p[i + 1] == "-": s.hide |= set(range(int(p[i]), int(p[i + 2]) + 1)); i += 3
                    else: s.hide.add(int(p[i])); i += 1
        s.ref = np.array(s.ref); s.i = s.ref[:, :3].astype(int); s.w = s.ref[:, 3:6]; s.o = s.ref[:, 6:9]
    def fit(s, bv): return (bv[s.i] * s.w[:, :, None]).sum(1) + s.o * np.array([abs(bv[a, j] - bv[b, j]) / d for j, (a, b, d) in enumerate(s.sc[k] for k in "xyz")])
    def wts(s, M): w = np.maximum((M[s.i] * np.abs(s.w)[:, :, None]).sum(1), 0); return w / np.maximum(w.sum(1, keepdims=True), 1e-9)

def find(n): return glob.glob(X + f"/*/*/{n}/*.mhclo")[0]
def clothes(body, name, src, bv=None, drop=None, tweak=None, sub=None):
    c = Clo(find(src)); bv = body.v if bv is None else bv; w = c.wts(G); p = body.pose(c.fit(bv), c.wts(W), w)
    if tweak: p = tweak(p, w)
    f = c.f if drop is None else c.f[~drop(p, w)[c.f[:, :, 0]].any(1)]
    e = c.f[:, :, 0]; n, lab = connected_components(coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), (len(p), len(p))))
    top = np.array([p[lab == i, 1].max() > 1.2 for i in range(n)])[lab]; col = np.full((len(p), 4), 255, np.uint8); col[:, 0] = top * 255      # rojo: prenda de arriba
    save(name, p, normals(p, e), c.t, w, f, col); return c

# caras: mezcla de rasgos; los objetivos solo mueven la cabeza
def S2(n, x): return [(n.replace("*", c), x) for c in "lr"]
FACES = {"m": [
    [("head/head-oval", .5), ("nose/nose-scale-horiz-incr", .2), ("chin/chin-width-incr", .25)],
    [("head/head-rectangular", .7), ("nose/nose-hump-incr", .5), ("chin/chin-prominent-incr", .35), ("mouth/mouth-scale-horiz-incr", .3)],
    [("head/head-round", .6), ("nose/nose-flaring-incr", .8), ("nose/nose-scale-horiz-incr", .5), ("mouth/mouth-lowerlip-volume-incr", .7), ("mouth/mouth-upperlip-volume-incr", .6)],
    [("head/head-diamond", .6), ("nose/nose-scale-vert-incr", .3), ("chin/chin-height-incr", .3)] + S2("cheek/*-cheek-bones-incr", .8) + S2("eyes/*-eye-epicanthus-in", .5),
    [("head/head-square", .7), ("nose/nose-width1-incr", .6), ("chin/chin-cleft-incr", .7), ("head/head-age-incr", .45)] + S2("eyes/*-eye-bag-incr", .5),
    [("head/head-invertedtriangular", .6), ("nose/nose-curve-concave", .5), ("mouth/mouth-scale-horiz-decr", .3), ("head/head-age-decr", .3)] + S2("cheek/*-cheek-volume-decr", .5)],
 "f": [
    [("head/head-oval", .6), ("mouth/mouth-upperlip-volume-incr", .3)],
    [("head/head-round", .6), ("nose/nose-flaring-incr", .6), ("nose/nose-scale-horiz-incr", .35), ("mouth/mouth-lowerlip-volume-incr", .7), ("mouth/mouth-upperlip-volume-incr", .6)],
    [("head/head-diamond", .6), ("nose/nose-hump-incr", .35)] + S2("cheek/*-cheek-bones-incr", .8) + S2("eyes/*-eye-epicanthus-in", .5),
    [("head/head-square", .5), ("chin/chin-prominent-incr", .3), ("mouth/mouth-scale-horiz-incr", .3), ("head/head-age-incr", .35)],
    [("head/head-invertedtriangular", .6), ("nose/nose-curve-concave", .4), ("head/head-age-decr", .2)],
    [("head/head-rectangular", .5), ("nose/nose-scale-vert-incr", .3), ("nose/nose-width1-incr", .4)] + S2("cheek/*-cheek-volume-decr", .4)]}
ETH = {"m": [None, "caucasian", "african", "asian", "caucasian", "african"], "f": [None, "african", "asian", "caucasian", "asian", "african"]}
BROW = {"m": ["eyebrow001", "eyebrow006", "eyebrow008", "eyebrow002", "eyebrow006", "eyebrow001"], "f": ["eyebrow003", "eyebrow004", "eyebrow010", "eyebrow003", "eyebrow004", "eyebrow010"]}
HEADW = np.clip((G[:, 2] - .35) / .5, 0, 1)[:, None]
def face(body, i):
    g = "male" if body.sex == "m" else "female"; d = sum(target(n if not n.startswith(("cheek/", "eyes/")) else n) * x for n, x in FACES[body.sex][i])
    if ETH[body.sex][i]: d = d + (target(f"macrodetails/{ETH[body.sex][i]}-{g}-young") - sum(target(f"macrodetails/{e}-{g}-young") * w for e, w in (("caucasian", .4), ("african", .25), ("asian", .35)))) * .75
    HW = np.where(np.arange(len(BV))[:, None] < 13380, HEADW, 0); d = np.where(np.arange(len(BV))[:, None] < 13380, d, d * (np.abs(BV[:, 1:2] - body.eye[1]) < 2.2)); hw = HEADW.copy(); hw[13380:] = 1; v = body.v + d * hw
    # todas las cabezas comparten ojos, coronilla y ancho: así los mismos cascos y peinados sirven para todas
    e0, e1 = body.eye, joint(v, "eye.L"); q = body.v[:13380]; r = v[:13380]; h = G[:13380, 2] > .95; up = (q[h, 1].max() - e0[1]) / (r[h, 1].max() - e1[1]); wd = np.abs(q[h & (q[:, 1] > e0[1] + .4), 0]).max() / np.abs(r[h & (q[:, 1] > e0[1] + .4), 0]).max(); bk = (q[h, 2].min() - e0[2]) / (r[h, 2].min() - e1[2])
    w = v - np.array([0, e1[1], e1[2]]); t = np.clip((w[:, 1] + .3) / .6, 0, 1); w[:, 0] *= 1 + (wd - 1) * t; w[:, 1] = np.where(w[:, 1] > 0, w[:, 1] * up, w[:, 1]); b = np.clip(-w[:, 2] / 1.5, 0, 1); w[:, 2] *= 1 + (bk - 1) * b
    return v + (w + np.array([0, e0[1], e0[2]]) - v) * hw

# atlas de piel: la cabeza y las manos ocupan casi toda la textura
def atlas():
    pick = {"m": ("young_caucasian_male", "young_african_male"), "f": ("young_caucasian_female", "young_african_female")}
    for s, (a, b) in pick.items():
        for n, q in (("clara", a), ("oscura", b)): Image.open(glob.glob(SYS + f"skins/{q}/*diffuse*.png")[0]).convert("RGB").resize((2048, 2048)).save(f"{OUT}/piel_{s}_{n}.jpg", quality=90)

def tex(src, out, size, mode, goal=.5, ao=None):
    im = Image.open(src).convert("RGBA").resize((size, size), Image.LANCZOS); a = np.asarray(im).astype(float) / 255
    if mode == "normal": Image.fromarray((a[:, :, :3] * 255).astype(np.uint8)).save(f"{OUT}/{out}.jpg", quality=88); return
    g = a[:, :, :3] @ [.3, .6, .1]; m = a[:, :, 3] > .5; g = g / max(g[m].mean(), .01) * goal if mode != "liso" else np.full_like(g, goal)
    if mode == "suave": g = goal * (g / goal) ** .4
    if ao and os.path.exists(ao): g = g * (np.asarray(Image.open(ao).convert("L").resize((size, size))) / 255.)
    g = (np.clip(g, 0, 1) * 255).astype(np.uint8)
    if mode == "alfa": Image.fromarray(np.dstack([g, g, g, (a[:, :, 3] * 255).astype(np.uint8)])).save(f"{OUT}/{out}.png")
    else: Image.fromarray(g).save(f"{OUT}/{out}.jpg", quality=88)
HAIR = {"short01": "short01", "short02": "short02", "short04": "short04", "afro01": "afro01", "bob01": "bob01", "ponytail0": "ponytail01", "braid01": "braid01", "short03": "short03", "rehmanpol": "rehmanpolanski_hair_bun_brown", "bigote": "rehmanpolanski_moustache_viking", "barba": "grinsegold_beard_sigmund_wip"}
SUIT = {"m_camisa": ("male_casualsuit01", "suave"), "m_franela": ("male_casualsuit06", "liso"), "f_franela": ("female_casualsuit01", "liso")}
def textures():
    for k, n in HAIR.items():
        d = os.path.dirname(find(n)); q = [f for f in glob.glob(d + "/*.png") if "ormal" not in f and "_h" not in os.path.basename(f)[-7:] and "_s." not in f]; tex(q[0], "pelo_" + k, 1024, "alfa", .42)
    for n in sorted(set(sum(BROW.values(), []))): tex(os.path.dirname(find(n)) + f"/{n}.png", n, 256, "alfa", .4)
    for k, (n, mode) in SUIT.items():
        d = os.path.dirname(find(n)) + "/" + n; tex(d + "_diffuse.png", "tela_" + k, 1024, mode, .62, d + "_ao.png"); tex(d + "_normal.png", "tela_" + k + "_n", 1024, "normal")
    d = os.path.dirname(find("shoes01")); Image.open(d + "/shoes01_diffuse.png").convert("RGB").resize((512, 512)).save(OUT + "/zapatos.jpg", quality=88)
    Image.open(SYS + "eyes/materials/brown_eye.png").convert("RGBA").resize((512, 512)).save(OUT + "/ojo.png")

def bloused(p, w):                                  # bota del pantalón recogida dentro de la bota
    p = p.copy()
    for sg, k in ((1, 8), (-1, 11)):
        m = (w[:, k] + w[:, k + 1] > .5); c = np.array([sg * .1, 0, -.006]); q = p[m] - c; r = np.hypot(q[:, 0], q[:, 2]); lim = np.interp(p[m][:, 1], [.0, .19, .235, .30, .45], [.036, .04, .072, .074, .2])
        s = np.minimum(1, lim / np.maximum(r, 1e-6)); q[:, 0] *= s; q[:, 2] *= s; p[m] = np.stack([q[:, 0] + c[0], p[m][:, 1], q[:, 2] + c[2]], 1)
    return p

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); atlas(); textures()
    for sex, mus in (("m", "average"), ("f", "average")):
        b = Body(sex, mus); print(sex, "hombro", b.sh, "cadera", b.hip, "ojo", b.eye, "mentón", b.chin, "pie", b.foot)
        full = b.pose(b.v, W, G); nb = normals(full, BF[:, :, 0]); print("alto", full[:13380].max(0), full[:13380].min(0))
        neck = full[:, 1] > 1.545
        for st, src in (("campana", "male_casualsuit01"), ("camisa", "male_casualsuit01"), ("franela", "male_casualsuit06" if sex == "m" else "female_casualsuit01")):
            c = clothes(b, f"ropa_{sex}_{st}", src, tweak=bloused if st == "campana" else None)
            hid = np.zeros(len(BV), bool); hid[list(c.hide)] = True; vi = BF[:, :, 0]
            keep = ~hid[vi].any(1) & (G[vi][:, :, [8, 9, 11, 12, 0, 7, 10]].sum(2) < .3).all(1) & ~neck[vi].all(1); save(f"piel_{sex}_{st}", full, nb, BT, G, BF[keep])
        for i in range(6):
            v = face(b, i); p = b.pose(v, W, G); vi = BF[:, :, 0]; hd = neck[vi].all(1) & (G[vi][:, :, 2] + G[vi][:, :, 1] > .8).all(1)
            save(f"cara_{sex}{i}", p, normals(p, vi), BT, G, BF[hd]); clothes(b, f"ojos_{sex}{i}", "high-poly", v); clothes(b, f"cejas_{sex}{i}", BROW[sex][i], v)
            if sex == "m": clothes(b, f"vello_bigote{i}", "rehmanpolanski_moustache_viking", v); clothes(b, f"vello_barba{i}", "grinsegold_beard_sigmund_wip", v)
        for h in (("short01", "short02", "short04", "afro01") if sex == "m" else ("bob01", "ponytail01", "braid01", "short03", "afro01", "rehmanpolanski_hair_bun_brown")): clothes(b, f"pelo_{sex}_{h[:9].rstrip('_')}", h)
        clothes(b, f"zapatos_{sex}", "shoes01"); clothes(b, f"gorra_{sex}", "toigo_maga_hat")
