"""Convierte árboles escaneados de Poly Haven (CC0) al formato del juego: tronco simplificado y follaje en tarjetas retratadas de las hojas reales.
Uso: python arboles.py <carpeta con los gltf> [tree1 tree2 ...]. Requiere numpy, scipy, pillow y meshoptimizer."""
import sys, os, json, struct, numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2
from scipy.ndimage import distance_transform_edt, binary_closing
import io
D = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
def simplify(f, v, target):
    import ctypes as C; from meshoptimizer._loader import lib; z = C.c_size_t
    fn = C.CDLL(lib._name).meshopt_simplify; fn.restype = z; fn.argtypes = [C.c_void_p, C.c_void_p, z, C.c_void_p, z, z, z, C.c_float, C.c_uint, C.c_void_p]
    d = np.zeros(f.size, np.uint32); a = f.ravel().astype(np.uint32); b = np.ascontiguousarray(v, np.float32); k = fn(d.ctypes.data, a.ctypes.data, len(a), b.ctypes.data, len(b), 12, target * 3, .2, 0, None); return d[:k].reshape(-1, 3).astype(int)
def weld(v, f): u, i = np.unique(v.round(4), axis=0, return_inverse=True); f = i.ravel()[f]; return u, f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
def normals(v, f): n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); [np.add.at(n, f[:, i], c) for i in range(3)]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def read(n, node):
    """(material, vértices, uv, triángulos) de cada pieza, en metros."""
    j = json.load(open(f"{D}/{n}/{n}.gltf")); buf = open(f"{D}/{n}/{j['buffers'][0]['uri']}", "rb").read(); r = []
    def acc(i): a = j["accessors"][i]; w = j["bufferViews"][a["bufferView"]]; t = np.dtype({5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]); c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]; return np.ndarray((a["count"], c), t, buf, w.get("byteOffset", 0) + a.get("byteOffset", 0), (w.get("byteStride") or t.itemsize * c, t.itemsize)).copy()
    for i, p in enumerate(j["meshes"][node]["primitives"]): m = j["materials"][p["material"]]; r.append((m["name"], acc(p["attributes"]["POSITION"]).astype(float), acc(p["attributes"]["TEXCOORD_0"]).astype(float), acc(p["indices"]).reshape(-1, 3).astype(int), f"{D}/{n}/" + j["images"][j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]["uri"]))
    return r
def write(n, v, nr, c, uv, uv2, f):
    with open(f"{OUT}/veg_{n}.msh", "wb") as o:
        o.write(struct.pack("<III", len(v), len(f), 0))
        for a, d in ((v, "<f4"), (nr, "<f4"), (c, "u1"), (uv, "<f4"), (uv2, "<f4"), (f, "<i4")): o.write(np.ascontiguousarray(a).astype(d).tobytes())
    print(n, len(v), "vért", len(f), "tri", v.min(0).round(2), v.max(0).round(2), flush=True)
def cards(name, v, uv, f, tex, twig, size, gain):
    """Atlas 2x2: cada cuadro es una ramita real vista de frente, por puntos muestreados sobre sus triángulos."""
    rnd = np.random.default_rng(3); im = np.asarray(Image.open(tex).convert("RGB")).astype(float) / 255; H, W = im.shape[:2]; c = v[f].mean(1); out = np.zeros((1024, 1024, 4)); N = 512; tc = twig[0][twig[1]].mean(1) if twig else None
    for q in range(4):
        best = max(rnd.integers(len(c), size=24), key=lambda i: (np.abs(c - c[i]) < size * .5).all(1).sum()) if q else rnd.integers(len(c)); o = c[best]; s = np.linalg.norm(c - o, axis=1) < size * .5 * (.85 + .15 * rnd.random()); p = v[f[s]]; e = np.linalg.eigh(np.cov(p.reshape(-1, 3).T))[1]; ax, ay, az = e[:, 2], e[:, 1], e[:, 0]; s &= np.abs((c - o) @ az) < size * .13; p = v[f[s]]; img = np.zeros((N, N, 4))
        def splat(P, U, col, k, back):
            a = rnd.random((len(P), k, 2)); a = np.where(a.sum(2, keepdims=True) > 1, 1 - a, a); w = np.dstack([1 - a.sum(2), a]); x = np.einsum("tkc,tcd->tkd", w, P).reshape(-1, 3) - o; nm = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); nm /= np.maximum(np.linalg.norm(nm, axis=1, keepdims=True), 1e-12)
            X = ((x @ ax / size + .5) * (N - 1)).round().astype(int); Y = ((.5 - x @ ay / size) * (N - 1)).round().astype(int); g = (X > 2) & (X < N - 3) & (Y > 2) & (Y < N - 3); z = x @ az
            if col is None: t = np.einsum("tkc,tcd->tkd", w, U).reshape(-1, 2) % 1; cc = im[(t[:, 1] * (H - 1)).astype(int), (t[:, 0] * (W - 1)).astype(int)]
            else: cc = np.tile(col, (len(x), 1))
            g &= cc.sum(1) > .16                       # el borde negro de la foto no es hoja
            cc = cc * np.repeat(.72 + .38 * np.abs(nm @ (az * .8 + ay * .6)), k)[:, None] * (.78 + .22 * np.clip(z / size * 3 + .6, 0, 1))[:, None]; i = np.argsort(z[g]); img[Y[g][i], X[g][i]] = np.c_[cc[g][i], np.ones(g.sum())]
        if twig: m = np.linalg.norm(tc - o, axis=1) < size * .45; splat(twig[0][twig[1][m]], None, np.array([.30, .23, .16]), 60, True)
        splat(p, uv[f[s]], None, int(np.clip(9e5 / max(len(p), 1), 12, 900)), False)
        a = binary_closing(img[:, :, 3] > 0, iterations=1); i = distance_transform_edt(img[:, :, 3] == 0, return_distances=False, return_indices=True); img = np.dstack([img[:, :, :3][i[0], i[1]], a]); out[q // 2 * N:q // 2 * N + N, q % 2 * N:q % 2 * N + N] = img
    m = out[:, :, 3] > .5; rgb = out[:, :, :3]; rgb *= np.array(gain) / rgb[m].mean(0) * .65 + .35; b = io.BytesIO(); Image.fromarray((np.clip(np.dstack([rgb, out[:, :, 3]]), 0, 1) * 255).astype(np.uint8)).save(b, "PNG"); open(f"{OUT}/leaf_{name}.dat", "wb").write(b.getvalue()); print("atlas", name, "lleno", round(m.mean(), 2), flush=True)
def foliage(n, v, f, count, size, seed):
    """Una tarjeta por ramita, orientada como sus hojas; las normales miran hacia fuera de la copa para que la luz la modele."""
    rnd = np.random.default_rng(seed); c = v[f].mean(1); s = c[rnd.choice(len(c), min(len(c), count * 30), replace=False)]; k, lab = kmeans2(s, count, 6, minit="points", seed=seed); mid = c.mean(0); ext = np.ptp(c, axis=0) / 2; V = []; N = []; C = []; U = []; F = []
    for i in range(count):
        q = s[lab == i]
        if len(q) < 4: continue
        e = np.linalg.eigh(np.cov(q.T) + np.eye(3) * 1e-9)[1]; t = rnd.random() * 6.283; nz = e[:, 0] + rnd.normal(size=3) * .35; nz /= np.linalg.norm(nz); a = np.cross(nz, [np.cos(t), .3, np.sin(t)]); a /= np.linalg.norm(a); b = np.cross(nz, a); h = size * rnd.uniform(.42, .62); o = (k[i] - mid) / ext; r = np.linalg.norm(o); nn = o / max(r, 1e-6) * .9 + [0, .45, 0]
        p = k[i] + np.array([-a - b, a - b, a + b, -a + b]) * h; u0 = np.array([rnd.integers(2), rnd.integers(2)]) * .5; ao = np.clip(.38 + .5 * r + .22 * o[1], .3, 1); warm = rnd.normal() * .06
        z = len(V) * 4; V.append(p); m = nn + (p - k[i]) / h * .25; N.append(m / np.linalg.norm(m, axis=1, keepdims=True)); C.append(np.tile(np.clip([(.5 + warm) * 255, 127, (.47 - warm) * 255, ao * 255], 0, 255), (4, 1))); U.append(u0 + np.array([[0, 1], [1, 1], [1, 0], [0, 0]]) * .5); F += [[z, z + 1, z + 2], [z, z + 2, z + 3]]
    V = np.concatenate(V); write(n + "_leaf", V, np.concatenate(N), np.concatenate(C), np.concatenate(U), np.zeros((len(V), 2)), np.array(F))
def wood(n, parts, tris):
    V = []; F = []; z = 0
    for (v, f), t in zip(parts, tris): v, f = weld(v, f); f = simplify(f, v, t); u, i = np.unique(f, return_inverse=True); V.append(v[u]); F.append(i.reshape(-1, 3) + z); z += len(u)
    v = np.concatenate(V); f = np.concatenate(F); write(n, v, normals(v, f), np.tile([127, 127, 127, 255], (len(v), 1)), v[:, :2], np.c_[v[:, 2], np.full(len(v), 12.)], f[:, ::-1])
def fit(parts, H, yaw=0., mirror=1.):
    """Pie del tronco en el origen, altura H, giro y espejo para sacar variantes de un mismo árbol."""
    a = np.concatenate([p[1] for p in parts]); lo = a[:, 1].min(); k = H / (np.ptp(a[:, 1])); foot = a[a[:, 1] < lo + .04 * np.ptp(a[:, 1])].mean(0); foot[1] = lo; c, s = np.cos(yaw), np.sin(yaw); M = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) @ np.diag([mirror, 1, 1]) * k
    return [(p[0], (p[1] - foot) @ M.T - [0, .12, 0], p[2], p[3] if mirror > 0 else p[3][:, ::-1], p[4]) for p in parts]
# nombre: modelo, malla, altura, giro, espejo, tarjetas, tamaño, triángulos de madera, atlas y color medio
G = (.27, .36, .13)
SETS = {"tree1": ("tree_small_02", 0, 6.2, 0, 1, 1700, .68, 2600, "tree", G), "tree2": ("tree_small_02", 0, 7., 2.2, -1, 1700, .75, 2600, None, G), "tree3": ("island_tree_02", 0, 5., 1., 1, 1700, .66, 3000, None, G), "treefar": ("tree_small_02", 0, 7.2, 4., 1, 420, 1.35, 420, None, G),
        "coffee1": ("searsia_lucida", 2, 1.9, 0, 1, 260, .42, 500, "coffee", (.17, .29, .10)), "coffee2": ("searsia_lucida", 3, 1.75, 1.5, 1, 240, .42, 500, None, G)}
for n in sys.argv[2:] or SETS:
    m, node, H, yaw, mir, cnt, size, tw, atlas, gain = SETS[n]; ps = fit(read(m, node), H, yaw, mir); leaf = next(p for p in ps if "leaves" in p[0]); rest = sorted((p for p in ps if p is not leaf), key=lambda p: "branch" in p[0] or "twig" in p[0])
    if atlas: cards(atlas, leaf[1], leaf[2], leaf[3], leaf[4], (rest[-1][1], rest[-1][3]), size, gain)
    foliage(n, leaf[1], leaf[3], cnt, size, len(n) + node); wood(n, [(p[1], p[3]) for p in rest], [int(tw * .5)] * len(rest))
