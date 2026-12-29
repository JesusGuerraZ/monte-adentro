"""Cuerpos equipados, casco y sombrero a partir de personajes CC0 de Grab3D, llevados al esqueleto del juego.
Uso: python cuerpos.py <carpeta con los *-rigged.glb> [nombre...]. Requiere numpy, pillow y meshoptimizer. Ver CREDITOS.md."""
import sys, os, io, json, struct, numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
D = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "cuerpo"); A40 = np.radians(40)
BONES = ["pelvis", "chest", "head", "ual", "fal", "uar", "far", "thl", "shl", "ftl", "thr", "shr", "ftr"]
GROUP = {"Hips": 0, "Spine": 1, "Spine01": 1, "Spine02": 1, "neck": 1, "LeftShoulder": 1, "RightShoulder": 1, "Head": 2, "head_end": 2, "headfront": 2, "LeftArm": 3, "LeftForeArm": 4, "LeftHand": 4, "RightArm": 5, "RightForeArm": 6, "RightHand": 6,
         "LeftUpLeg": 7, "LeftLeg": 8, "LeftFoot": 9, "LeftToeBase": 9, "RightUpLeg": 10, "RightLeg": 11, "RightFoot": 12, "RightToeBase": 12}
# esqueleto final de 22 huesos (el de 13 solo sirve para llevar el modelo a la pose de reposo)
B22 = {k: i for i, k in enumerate(['Hips', 'Spine', 'Spine01', 'Spine02', 'neck', 'Head'] + [s + b for s in ('Left', 'Right') for b in ('Shoulder', 'Arm', 'ForeArm', 'Hand')] + [s + b for s in ('Left', 'Right') for b in ('UpLeg', 'Leg', 'Foot', 'ToeBase')])}; B22.update(head_end=5, headfront=5)
class Glb:
    def __init__(s, path):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; s.j = json.loads(b[20:20 + n]); s.b = b[28 + n:]; q = s.j["meshes"][0]["primitives"][0]; a = q["attributes"]; m = s.j["materials"][0]
        s.v = s.acc(a["POSITION"]).astype(float); s.n = s.acc(a["NORMAL"]).astype(float); s.uv = s.acc(a["TEXCOORD_0"]).astype(float); s.f = s.acc(q["indices"]).reshape(-1, 3).astype(int)
        J = s.acc(a["JOINTS_0"]); W = s.acc(a["WEIGHTS_0"]).astype(float); W /= W.sum(1, keepdims=True); sk = s.j["skins"][0]; names = [s.j["nodes"][k]["name"] for k in sk["joints"]]
        s.jt = {k: np.linalg.inv(x)[:3, 3] for k, x in zip(names, s.acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1))}
        s.w = np.zeros((len(s.v), 13)); s.hand = np.zeros(len(s.v)); g = np.array([GROUP[x] for x in names]); h = np.array(["Hand" in x for x in names])
        s.w22 = np.zeros((len(s.v), 22)); g22 = np.array([B22[x] for x in names]); [np.add.at(s.w22, (np.arange(len(s.v)), g22[J[:, k]]), W[:, k]) for k in range(4)]
        for k in range(4): np.add.at(s.w, (np.arange(len(s.v)), g[J[:, k]]), W[:, k]); s.hand += W[:, k] * h[J[:, k]]
        s.base = s.img(m["pbrMetallicRoughness"]["baseColorTexture"]["index"]); s.orm = s.img(m["pbrMetallicRoughness"]["metallicRoughnessTexture"]["index"]); s.nrm = s.img(m["normalTexture"]["index"])
        c = np.asarray(s.base).astype(float) / 255; H = c.shape[0]; s.c = c[(s.uv[:, 1] % 1 * (H - 1)).astype(int), (s.uv[:, 0] % 1 * (H - 1)).astype(int)]
    def acc(s, i):
        a = s.j["accessors"][i]; v = s.j["bufferViews"][a["bufferView"]]; t = np.dtype({5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]); c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        return np.ndarray((a["count"], c), t, s.b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or t.itemsize * c, t.itemsize)).copy()
    def img(s, t): v = s.j["bufferViews"][s.j["images"][s.j["textures"][t]["source"]]["bufferView"]]; o = v.get("byteOffset", 0); return Image.open(io.BytesIO(s.b[o:o + v["byteLength"]])).convert("RGB")

def simplify(dst, f, v, at, wt, target):
    """meshopt_simplifyWithAttributes; el paquete de Python declara mal sus argumentos."""
    import ctypes as C; from meshoptimizer._loader import lib; fn = C.CDLL(lib._name).meshopt_simplifyWithAttributes; z = C.c_size_t
    fn.restype = z; fn.argtypes = [C.c_void_p, C.c_void_p, z, C.c_void_p, z, z, C.c_void_p, z, C.c_void_p, z, C.c_void_p, z, C.c_float, C.c_uint, C.c_void_p]
    a, b, c, d = f.ravel().astype(np.uint32), np.ascontiguousarray(v, np.float32), np.ascontiguousarray(at, np.float32), np.array(wt, np.float32); return fn(dst.ctypes.data, a.ctypes.data, len(a), b.ctypes.data, len(b), 12, c.ctypes.data, 4 * at.shape[1], d.ctypes.data, len(d), None, target, .05, 0, None)
def align(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); c = a @ b; v = np.cross(a, b); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def rot(ax, t):
    ax = ax / np.linalg.norm(ax); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); s, c = np.sin(t)[:, None, None], np.cos(t)[:, None, None]; return np.eye(3) + s * K + (1 - c) * (K @ K)

def curl(g, v, n, sd, grip):
    """Cierra los dedos: dobla la mano alrededor del eje de los nudillos."""
    k = "Left" if sd > 0 else "Right"; H = g.jt[k + "Hand"]; E = g.jt[k + "ForeArm"]; m = (g.hand > .5) & (np.sign(v[:, 0]) == sd); q = v[m]; c = q.mean(0); w, e = np.linalg.eigh(np.cov((q - c).T))
    lg = e[:, 2] * np.sign(e[:, 2] @ (c - E)); pn = e[:, 0]; pn = pn * np.sign(pn @ np.array([-sd, -.6, 0.])); ax = np.cross(lg, pn)          # largo, palma y nudillos
    a = (v - H) @ lg; L = a[m].max(); k0 = L * .50; wd = (v - c) @ ax; thumb = np.clip((np.abs((v - c) @ np.array([0, 0, 1.])) - .035) / .02, 0, 1) * ((v - c) @ np.array([0, 0, 1.]) > 0)
    s = np.clip(a - k0, 0, None) * m * (1 - thumb * .75); R = (L - k0) / grip; p0 = v - s[:, None] * lg; h = (v - H) @ pn
    th = s / R; piv = p0 + (R - h[:, None] * 0) * pn; r = p0 - piv; M = rot(ax, th); o = np.einsum("nij,nj->ni", M, r) + piv; t = m & (s > 0); v = v.copy(); n = n.copy(); v[t] = o[t]; n[t] = np.einsum("nij,nj->ni", M[t], n[t]); return v, n

def pose(g, grip=2.4, girth=1.):
    v, n = g.v, g.n; J = g.jt
    for sd in (1, -1): v, n = curl(g, v, n, sd, grip)
    hip = (J["LeftUpLeg"] + J["RightUpLeg"]) / 2; sh = (J["LeftArm"] + J["RightArm"]) / 2; cx = hip[0]; T = []; N = []
    y = np.interp(v[:, 1], [hip[1], sh[1]], [.90, 1.475]); y = np.where(v[:, 1] < hip[1], .90 + (v[:, 1] - hip[1]), np.where(v[:, 1] > sh[1], 1.475 + v[:, 1] - sh[1], y))
    trunk = np.stack([(v[:, 0] - cx) * girth * .195 / ((J["LeftArm"][0] - J["RightArm"][0]) / 2), y, (v[:, 2] - (hip[2] + sh[2]) / 2) * girth], 1); T = [trunk] * 3; N = [n] * 3
    def seg(a, b, a2, b2):
        u, u2 = (b - a) / np.linalg.norm(b - a), (b2 - a2) / np.linalg.norm(b2 - a2); R = align(u, u2); q = v - a; x = q @ u; L, L2 = np.linalg.norm(b - a), np.linalg.norm(b2 - a2)
        x2 = np.where(x > L, L2 + x - L, x * L2 / L); T.append(a2 + (q - x[:, None] * u) * girth @ R.T + x2[:, None] * u2); N.append(n @ R.T)
    for s, sg in (("Left", 1), ("Right", -1)):
        u = np.array([sg * np.sin(A40), -np.cos(A40), 0]); S = np.array([sg * .195, 1.5, 0]); seg(J[s + "Arm"], J[s + "ForeArm"], S, S + u * .29); seg(J[s + "ForeArm"], J[s + "Hand"], S + u * .29, S + u * .53)
    for s, sg in (("Left", 1), ("Right", -1)):
        h, k, an = np.array([sg * .1, .9, 0]), np.array([sg * .1, .49, 0]), np.array([sg * .1, .10, -.02]); seg(J[s + "UpLeg"], J[s + "Leg"], h, k); seg(J[s + "Leg"], J[s + "Foot"], k, an)
        d = J[s + "ToeBase"] - J[s + "Foot"]; R = rot(np.array([0, 1., 0]), np.array([-np.arctan2(d[0], d[2]) * .7]))[0]; q = (v - J[s + "Foot"]) @ R.T + an; q[:, 1] = v[:, 1] * .10 / J[s + "Foot"][1]; T.append(q); N.append(n @ R.T)
    w = g.w; p = sum(w[:, i:i + 1] * T[i] for i in range(13)); m = sum(w[:, i:i + 1] * N[i] for i in range(13)); return p, m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)

def smooth(f, x, k):
    for _ in range(k): t = x[f].mean(1); s = np.zeros(len(x)); c = np.zeros(len(x)); [(np.add.at(s, f[:, i], t), np.add.at(c, f[:, i], 1)) for i in range(3)]; x = s / np.maximum(c, 1)
    return x
def save(name, g, v, n, w, f, col, tris):
    u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); v, n, uv, w, col = v[u], n[u], g.uv[u], w[u], col[u]
    if len(f) > tris:
        dst = np.zeros(f.size, np.uint32); at = np.ascontiguousarray(np.hstack([n, uv * 2]).astype(np.float32)); k = simplify(dst, f, v, at, [.4, .4, .4, .6, .6], tris * 3)
        f = dst[:k].reshape(-1, 3).astype(int); u, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); v, n, uv, w, col = v[u], n[u], uv[u], w[u], col[u]
    e = np.r_[f[:, :2], f[:, 1:]]; _, inv = np.unique(v.round(4), axis=0, return_inverse=True); inv = inv.ravel(); lab = connected_components(coo_matrix((np.ones(len(e)), (inv[e[:, 0]], inv[e[:, 1]])), (inv.max() + 1,) * 2))[1][inv]; big = np.bincount(lab[f[:, 0]], minlength=lab.max() + 1) > len(f) * .004; f = f[big[lab[f[:, 0]]]]      # fuera migas sueltas
    b = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, b, 1); q /= np.maximum(q.sum(1, keepdims=True), 1e-9); N = len(v); os.makedirs(OUT, exist_ok=True)
    with open(f"{OUT}/{name}.msh", "wb") as o:
        o.write(struct.pack("<III", N, len(f), 7))
        for a, d in ((v, "<f4"), (n, "<f4"), (col, "u1"), (v[:, :2], "<f4"), (np.stack([v[:, 2], np.zeros(N)], 1), "<f4"), (f[:, ::-1], "<i4"), (b, "<i4"), (q, "<f4"), (uv, "<f4")): o.write(np.ascontiguousarray(a).astype(d).tobytes())
    print(name, N, "vért", len(f), "tri", v.min(0).round(3), v.max(0).round(3), flush=True)
def color(*ch): c = np.zeros((len(ch[0]), 4), np.uint8); [c.__setitem__((slice(None), i), np.clip(x, 0, 1) * 255) for i, x in enumerate(ch)]; c[:, 3] = 255; return c

# modelo: archivo, caras, cierre de la mano, y altura/color para separar la cabeza
SRC = {"militar_m": ("soldier", 60000), "militar_f": ("female-soldier", 60000), "campo_f": ("jungle-explorer", 50000), "civil_m": ("man-in-t-shirt", 40000)}
def build(name):
    file, tris = SRC[name]; g = Glb(f"{D}/{file}-rigged.glb"); p, n = pose(g); r, gr, b = g.c.T; f = g.f
    skin = smooth(f, ((r - gr > .11) & (r > .38) & (r - b > .13)).astype(float), 3) if name != "militar_m" else smooth(f, ((r - gr > .09) & (r > .4)).astype(float), 3)
    hd = g.w[:, 2]; neck = g.jt["Head"][1]; y = g.v[:, 1]
    sm = lambda x: (x > .5)
    gone = (hd > .5) & ~((skin > .5) & (y < neck - .02)) & ~((name != "militar_m") & (r - gr < .09) & (y < neck + .01)) | (y > neck + .02) & (hd > .2)          # el cuello propio se queda y tapa la unión
    vest = np.zeros(len(p))
    if name.startswith("militar"):                                   # chaleco: lo que sobresale del torso
        ch = g.w[:, 1] + g.w[:, 0]; rad = np.hypot(p[:, 0] / 1.25, p[:, 2]); vest = smooth(f, ((ch > .75) & (p[:, 1] > 1.04) & (p[:, 1] < 1.47) & (np.abs(p[:, 2]) > .105)).astype(float), 4)
        if name == "militar_f": vest = np.maximum(vest, smooth(f, ((r - gr > .03) & (r > .36) & (skin < .4) & (ch > .5) & (p[:, 1] > 1.0)).astype(float), 5) * 1.3)
    u = np.array([np.sin(A40), -np.cos(A40), 0]); al = (p - [.195, 1.5, 0]) @ u; band = np.clip(g.w[:, 3] * 2, 0, 1)      # brazo izquierdo: el shader pinta ahí el brazalete
    save(name, g, p, n, g.w22, f[~gone[f].any(1)], color(vest, skin * ((g.w[:, 3:7].sum(1) > .5) | (y > neck - .14)), band), tris)
    for k, im, q in (("", g.base, 90), ("_n", g.nrm, 92), ("_r", g.orm, 85)): im.save(f"{OUT}/{name}{k}.jpg", quality=q)
    if file in ("soldier", "jungle-explorer"):
        x, z = g.v[:, 0], g.v[:, 2]
        if file == "soldier": keep = (hd > .5) & (sm(1 - skin)) & ~((np.abs(x) < .078) & (y < 1.69) & (z > .0) & (r - gr > .05)) & ((y > 1.60) | (gr >= r - .04)); keep = (hd > .5) & (y > 1.635) & ~((np.abs(x) < .080) & (y < 1.682) & (z > -.01)) & ~((np.abs(x) < .092) & (y < 1.662))
        else: sat = (r - b) / np.maximum(r, .01); keep = (hd > .5) & (((np.hypot(x, z) > .118) & (y > 1.49) & (sat < .62)) | (y > 1.60)) 
        e = np.array([0, {"soldier": 1.655, "jungle-explorer": 1.53}[file], {"soldier": .125, "jungle-explorer": .10}[file]]); k = {"soldier": 1.03, "jungle-explorer": 1.12}[file]; q = (g.v - e) * k + [0, 1.7155, .105]; w = np.zeros((len(q), 22)); w[:, 5] = 1
        if file != "soldier": br = 1.765; q[:, 1] = np.where(q[:, 1] > br, br + (q[:, 1] - br) * .72, q[:, 1]) - .012; R = np.hypot(q[:, 0], q[:, 2] - .0); q[:, [0, 2]] *= np.where(R > .125, (.125 + (R - .125) * .62) / np.maximum(R, 1e-6), 1)[:, None]     # copa baja y ala corta: pava de campaña
        s = smooth(f, keep.astype(float), 2) > .5
        if file != "soldier":                                                      # el ala también se ve por debajo
            fl = f[s[f].all(1)][:, ::-1] + len(q); f = np.concatenate([f, fl]); s = np.r_[s, s]; q = np.concatenate([q, q - g.n * .003]); g.n = np.concatenate([g.n, -g.n]); w = np.concatenate([w, w]); g.uv = np.concatenate([g.uv, g.uv])
        save({"soldier": "casco", "jungle-explorer": "pava"}[file], g, q, g.n, w, f[s[f].all(1)], color(np.zeros(len(q)), skin if file == "soldier" else np.zeros(len(q))), 14000)
if __name__ == "__main__":
    for k in sys.argv[2:] or SRC: build(k)
