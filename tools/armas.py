"""Armas. +Z al frente, cañón en y=.062, empuñadura en el origen; la derecha del tirador es -X.
Uso: python -I tools/armas.py <carpeta con assault-rifle.glb y sniper-rifle.glb de vinish.dev> <carpeta bolt_action_rifle_7_62 de Poly Haven>
Fusil y fusil de precisión: vinish.dev (CC BY 4.0, modificados). Cerrojo: Poly Haven (CC0). AK y ametralladora: modelos propios."""
import sys, os, json, struct, io, numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
CLOTH, METAL, PAINT, RUBBER, WOOD, GLASS = 0, 3, 4, 5, 6, 7
def save(name, V, N, C, M, F, tc=None):
    n = len(V); assert np.isfinite(V).all() and F.max() < n
    with open(f"{OUT}/{name}.msh", "wb") as o:
        o.write(struct.pack("<III", n, len(F), 2 if tc is not None else 0))
        for a, d in ((V, "<f4"), (N, "<f4"), (C, "u1"), (V[:, :2], "<f4"), (np.stack([V[:, 2], M], 1), "<f4"), (F, "<i4")) + (((tc, "<f4"),) if tc is not None else ()): o.write(np.ascontiguousarray(a).astype(d).tobytes())
    print(name, n, "vért", len(F), "tri", V.min(0).round(3), V.max(0).round(3))
def rgba(c, n): h = [int(c[i:i + 2], 16) for i in (0, 2, 4)] + [255]; return np.tile(np.array(h, np.uint8), (n, 1))

# ---------- modelado propio: perfiles laterales extruidos con bisel y piezas de torno ----------
def ears(p):
    ix = list(range(len(p))); out = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(ix) > 3:
        for k in range(len(ix)):
            a, b, c = ix[k - 1], ix[k], ix[(k + 1) % len(ix)]
            if cr(p[a], p[b], p[c]) <= 1e-12: continue
            if any(min(cr(p[a], p[b], p[q]), cr(p[b], p[c], p[q]), cr(p[c], p[a], p[q])) >= 0 for q in ix if q not in (a, b, c)): continue
            out.append((a, b, c)); ix.pop(k); break
        else: ix.pop(0)
    return out + [tuple(ix)]
class Gun:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.m = []; s.n = 0
    def put(s, v, f, col, mat): v = np.asarray(v, float); s.v.append(v); s.f.append(np.asarray(f, int) + s.n); s.c.append(rgba(col, len(v))); s.m.append(np.full(len(v), mat)); s.n += len(v)
    def ext(s, poly, w, b, col, mat, x=0.):
        """Perfil (z, y) con medio ancho w y bisel b."""
        p = np.array(poly, float); a = np.roll(p, -1, 0); area = (p[:, 0] * a[:, 1] - a[:, 0] * p[:, 1]).sum(); p = p if area > 0 else p[::-1]; k = len(p)
        e = np.roll(p, -1, 0) - p; e /= np.linalg.norm(e, axis=1, keepdims=True); nr = np.stack([e[:, 1], -e[:, 0]], 1); q = nr + np.roll(nr, 1, 0); q /= np.maximum((q * nr).sum(1, keepdims=True), .35); r = p - q * b; rings = [(-w, r), (-w + b, p), (w - b, p), (w, r)]
        v = np.array([[x + X, y, z] for X, R in rings for z, y in R]); f = []
        for i in range(3):
            for j in range(k): A, B = i * k + j, i * k + (j + 1) % k; f += [(A, A + k, B), (B, A + k, B + k)]
        for t in ears(r): f += [t, tuple(3 * k + i for i in t[::-1])]
        s.put(v, f, col, mat)
    def box(s, z0, z1, y0, y1, w, col, mat, b=.0015, x=0.): s.ext([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], w, b, col, mat, x)
    def lathe(s, prof, col, mat, y=.062, x=0., n=20):
        """Perfil de torno [(z, radio)] a lo largo del cañón."""
        t = np.arange(n) / n * 2 * np.pi; pr = [(prof[0][0], 1e-5)] + list(prof) + [(prof[-1][0], 1e-5)]; v = np.array([[x + r * np.cos(a), y + r * np.sin(a), z] for z, r in pr for a in t]); f = []
        for i in range(len(pr) - 1):
            for j in range(n): A, B = i * n + j, i * n + (j + 1) % n; f += [(A, A + n, B), (B, A + n, B + n)]
        s.put(v, f, col, mat)
    def rod(s, a, b, r, col, mat, n=10):
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; u = np.cross(d, [0, 1, 0] if abs(d[1]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(d, u); t = np.arange(n) / n * 2 * np.pi; R = [(0, 1e-5), (0, r * .8), (r * .2, r), (L - r * .2, r), (L, r * .8), (L, 1e-5)]
        v = np.array([a + d * h + u * np.cos(q) * k + w * np.sin(q) * k for h, k in R for q in t]); f = []
        for i in range(5):
            for j in range(n): A, B = i * n + j, i * n + (j + 1) % n; f += [(A, B, A + n), (B, B + n, A + n)]
        s.put(v, f, col, mat)
    def done(s, name):
        V, F, C, M = np.concatenate(s.v), np.concatenate(s.f), np.concatenate(s.c), np.concatenate(s.m)
        a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; fn = np.cross(b - a, c - a); ar = np.linalg.norm(fn, axis=1); ok = ar > 1e-12; F, fn = F[ok], fn[ok]; u = fn / np.linalg.norm(fn, axis=1, keepdims=True)
        part = np.concatenate([np.full(len(v), i) for i, v in enumerate(s.v)])
        for i in range(len(s.v)):                                   # cada pieza con las caras hacia afuera
            t = part[F[:, 0]] == i; q = V[F[t]]; vol = np.einsum("ij,ij->i", q[:, 0] - q.mean((0, 1)), fn[t]).sum()
            if vol < 0: F[t] = F[t][:, ::-1]; fn[t] *= -1; u[t] *= -1
        _, w = np.unique(np.c_[V.round(5), part], axis=0, return_inverse=True); w = w.ravel(); at = {}
        for i, t in enumerate(F):
            for q in t: at.setdefault(w[q], []).append(i)
        nv = V[F].reshape(-1, 3); nn = np.zeros_like(nv)
        for i, t in enumerate(F):
            for j, q in enumerate(t): h = np.array(at[w[q]]); h = h[u[h] @ u[i] > .80]; g = fn[h].sum(0); nn[i * 3 + j] = g / np.linalg.norm(g)
        i = F.ravel(); save(name, nv, nn, C[i], M[i], np.arange(len(nv)).reshape(-1, 3)[:, ::-1])
K, K2, MAG = "1b1c1b", "262725", "232422"
def arc(z0, y0, z1, bend, d, a, b, n=9):
    """Proveedor curvo: del cuello (z0..z1, y0) hacia abajo y al frente."""
    t = np.linspace(0, 1, n); cz = bend * t ** 1.8; cy = -d * t; back = np.c_[z0 + cz, y0 + cy + a * t]; front = np.c_[z1 + cz - .004 * t, y0 + cy + b * t]; return np.r_[back, front[::-1]]
def ak():
    g = Gun(); w1, w2 = "7a4526", "6c3a1f"
    g.ext([(-.066, .014), (.135, .014), (.150, .022), (.212, .022), (.212, .074), (-.056, .074), (-.066, .06)], .0155, .002, K, METAL)
    g.ext([(-.062, .070), (.158, .070), (.158, .092), (.150, .099), (-.040, .099), (-.058, .090)], .0150, .0065, K2, METAL)
    for z in (.012, .044, .076, .108): g.ext([(z, .072), (z + .009, .072), (z + .009, .1003), (z, .1003)], .0159, .0068, K2, METAL)
    g.box(.160, .214, .068, .1, .0135, K, METAL, .003); g.ext([(.163, .1), (.207, .1), (.207, .103), (.163, .113)], .0065, .001, K2, METAL)
    g.box(.045, .125, .066, .088, .0006, "0c0d0c", METAL, .0002, -.0158); g.rod((-.014, .078, .118), (-.040, .080, .116), .0042, "3a3b38", METAL)
    g.ext([(-.03, .058), (-.022, .066), (.075, .071), (.078, .064), (-.02, .052)], .0011, .0004, "30312e", METAL, -.0168)
    g.ext([(-.066, .068), (-.066, .020), (-.10, .012), (-.304, -.062), (-.304, .046), (-.12, .066)], .0175, .0085, w1, WOOD); g.ext([(-.303, -.063), (-.311, -.060), (-.311, .044), (-.303, .047)], .0170, .003, "2d2e2b", METAL)
    g.ext([(-.026, .018), (.012, .018), (.004, -.018), (-.008, -.050), (-.026, -.096), (-.060, -.086), (-.048, -.045), (-.044, -.010)], .0140, .0065, "3a2418", RUBBER)
    g.ext([(.004, .018), (.080, .018), (.080, .010), (.068, -.017), (.010, -.017), (.008, -.0142), (.066, -.0142), (.0765, .012), (.004, .012)], .0045, .0008, K, METAL); g.ext([(.036, .018), (.044, .018), (.045, .002), (.052, -.010), (.047, -.011), (.039, .001)], .0030, .001, "4a4b47", METAL)
    m = arc(.082, .022, .146, .056, .188, 0, .030); g.ext(m, .0125, .003, MAG, METAL)
    for q in (.16, .42, .70): n = len(m) // 2; b, f = m[:n], m[n:][::-1]; g.ext([(b[i] * (1 - q) + f[i] * q) for i in range(1, n)] + [(b[i] * (1 - q - .07) + f[i] * (q + .07)) for i in range(n - 1, 0, -1)], .0142, .0012, MAG, METAL)
    e = m[len(m) // 2 - 1]; f = m[len(m) // 2]; g.ext([e, f, f + [.001, -.007], e + [-.001, -.007]], .0145, .001, K2, METAL)
    g.ext([(.212, .068), (.212, .030), (.24, .023), (.345, .030), (.362, .038), (.362, .068)], .0215, .0095, w2, WOOD); g.ext([(.222, .076), (.222, .101), (.23, .107), (.335, .104), (.342, .098), (.342, .076)], .0155, .0085, w2, WOOD)
    g.box(.360, .372, .034, .108, .0175, K, METAL, .004); g.box(.2115, .2185, .026, .104, .0200, K, METAL, .004)
    g.lathe([(.2, .0085), (.40, .0078), (.55, .0074)], K2, METAL); g.lathe([(.34, .0088), (.405, .0088)], K, METAL, .092)
    g.ext([(.392, .05), (.418, .05), (.418, .078), (.408, .104), (.392, .104)], .0105, .003, K, METAL); g.lathe([(.36, .0022), (.545, .0022)], "4c4d49", METAL, .043, n=8)
    g.ext([(.492, .048), (.525, .048), (.525, .075), (.516, .094), (.498, .094), (.492, .078)], .0105, .003, K, METAL); g.box(.5, .513, .092, .121, .0016, K2, METAL, .0005, -.0075); g.box(.5, .513, .092, .121, .0016, K2, METAL, .0005, .0075); g.rod((0, .09, .507), (0, .117, .507), .0014, K2, METAL, 6)
    g.lathe([(.535, .0098), (.575, .0112), (.58, .0105), (.58, .006)], K, METAL); g.rod((.0165, .03, -.02), (.0165, .03, -.012), .004, K2, METAL); g.done("gun_ak")
def mg():
    g = Gun(); p = "23241f"
    g.ext([(-.095, .020), (.115, .014), (.215, .020), (.215, .086), (-.095, .086)], .0205, .003, K, METAL); g.ext([(-.088, .084), (.160, .084), (.160, .106), (.140, .114), (-.060, .114), (-.088, .104)], .0195, .005, K2, METAL)
    for i in range(11): g.box(-.05 + i * .017, -.041 + i * .017, .113, .1195, .0105, K, METAL, .001)
    g.box(-.052, .137, .1125, .1155, .0088, K, METAL, .001)
    g.box(-.005, .058, .118, .156, .019, K, METAL, .005); g.lathe([(.0575, .0145), (.0595, .0145)], "7a2c1c", GLASS, .139); g.lathe([(-.0065, .0145), (-.0045, .0145)], "39505a", GLASS, .139)
    g.ext([(-.095, .084), (-.095, .024), (-.13, .018), (-.20, .006), (-.292, -.062), (-.304, -.060), (-.304, .072), (-.29, .080), (-.14, .080)], .0165, .007, p, RUBBER); g.ext([(-.303, -.064), (-.314, -.060), (-.314, .070), (-.303, .076)], .0175, .004, "141412", RUBBER); g.ext([(-.24, .035), (-.15, .04), (-.15, .052), (-.24, .052)], .0172, .0006, "0e0f0d", RUBBER)
    g.ext([(-.026, .02), (.012, .02), (.004, -.018), (-.008, -.050), (-.026, -.100), (-.062, -.090), (-.048, -.045), (-.044, -.010)], .0145, .0065, p, RUBBER)
    g.ext([(.004, .018), (.080, .018), (.080, .010), (.068, -.017), (.010, -.017), (.008, -.0142), (.066, -.0142), (.0765, .012), (.004, .012)], .0045, .0008, K, METAL); g.ext([(.036, .018), (.044, .018), (.045, .002), (.052, -.010), (.047, -.011), (.039, .001)], .0030, .001, "4a4b47", METAL)
    g.ext([(.062, .006), (.182, .006), (.188, -.02), (.182, -.105), (.07, -.105), (.060, -.02)], .044, .012, "4b5136", CLOTH, .022); g.box(.066, .180, -.004, .012, .046, "3a3f2a", CLOTH, .004, .022); g.box(.112, .134, -.06, .008, .0465, "2c2f20", CLOTH, .002, .022)
    for i in range(8): z = .118; x = .020 + i * .0072; y = .078 - i * i * .00135; g.rod((x, y, z - .032), (x, y, z + .012), .0050, "a87a2c", METAL, 8); g.rod((x, y, z + .012), (x, y, z + .028), .0032, "8a4a28", METAL, 8)
    g.ext([(.215, .078), (.215, .022), (.235, .014), (.385, .020), (.395, .030), (.395, .078)], .0235, .009, p, RUBBER)
    for i in range(5): g.box(.240 + i * .029, .256 + i * .029, .042, .056, .0238, "0b0c0b", RUBBER, .0004)
    g.lathe([(.2, .0155), (.36, .0150), (.42, .0125), (.68, .0112)], K2, METAL)
    for i in range(7): g.box(.222 + i * .026, .238 + i * .026, .083, .0875, .012, K, METAL, .0012)
    g.box(.215, .402, .076, .0845, .0135, K, METAL, .003); g.lathe([(.39, .0085), (.55, .0085), (.565, .011), (.585, .011)], K, METAL, .034); g.ext([(.56, .026), (.588, .026), (.588, .078), (.56, .078)], .0125, .003, K, METAL)
    g.ext([(.612, .054), (.634, .054), (.634, .078), (.627, .112), (.618, .112), (.612, .078)], .005, .0012, K, METAL)
    g.lathe([(.68, .0112), (.69, .0135), (.745, .0148), (.76, .0142), (.76, .007)], K, METAL)
    for a in range(6): t = a * np.pi / 3; g.rod((np.cos(t) * .0135, .062 + np.sin(t) * .0135, .70), (np.cos(t) * .0142, .062 + np.sin(t) * .0142, .742), .0024, "0a0a0a", METAL, 6)
    g.rod((-.0, .08, .345), (-.022, .118, .335), .0045, K, METAL); g.rod((-.022, .118, .29), (-.022, .118, .40), .0095, p, RUBBER, 12)
    for x in (-1, 1): g.rod((x * .010, .030, .54), (x * .050, -.128, .50), .0055, K, METAL); g.rod((x * .028, -.04, .522), (x * .050, -.128, .50), .0072, K2, METAL); g.ext([(.482, -.138), (.52, -.138), (.514, -.126), (.488, -.126)], .011, .003, K, RUBBER, x * .051)
    g.rod((-.02, .05, .06), (-.046, .052, .056), .0045, "3a3b38", METAL); g.done("gun_mg")

# ---------- modelos ajenos ----------
def glb(path):
    if path.endswith(".glb"): b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bins = [b[28 + n:]]
    else: j = json.load(open(path)); bins = [open(os.path.join(os.path.dirname(path), x["uri"]), "rb").read() for x in j["buffers"]]
    T = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; d = np.dtype(T[a["componentType"]]); c = NC[a["type"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride") or d.itemsize * c; raw = np.frombuffer(bins[v.get("buffer", 0)], np.uint8, st * (a["count"] - 1) + d.itemsize * c, o)
        x = np.lib.stride_tricks.as_strided(raw, (a["count"], d.itemsize * c), (st, 1)).copy().view(d).reshape(a["count"], c).astype(float); return x / np.iinfo(d).max if a.get("normalized") else x
    def tex(i): im = j["images"][j["textures"][i]["source"]]; v = j["bufferViews"][im["bufferView"]]; o = v.get("byteOffset", 0); return Image.open(io.BytesIO(bins[0][o:o + v["byteLength"]])).convert("RGB")
    out = []
    def walk(i, X):
        n = j["nodes"][i]; t = np.eye(4)
        if "matrix" in n: t = np.array(n["matrix"]).reshape(4, 4).T
        else:
            x, y, z, w = n.get("rotation", [0, 0, 0, 1]); R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]); t[:3, :3] = R * np.array(n.get("scale", [1, 1, 1])); t[:3, 3] = n.get("translation", [0, 0, 0])
        X = X @ t
        for p in j["meshes"][n["mesh"]]["primitives"] if "mesh" in n else []:
            a = p["attributes"]; v = acc(a["POSITION"]) @ X[:3, :3].T + X[:3, 3]; nn = acc(a["NORMAL"]) @ np.linalg.inv(X[:3, :3]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); uv = acc(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else np.zeros((len(v), 2)); out.append((n.get("name", ""), j["materials"][p["material"]], v, nn, uv, acc(p["indices"]).astype(int).reshape(-1, 3)))
        for c in n.get("children", []): walk(c, X)
    for r in j["scenes"][0]["nodes"]: walk(r, np.eye(4))
    return out, tex
def bring(name, path, fix, recol):
    parts, tex = glb(path); V, N, C, M, F = [], [], [], [], []; n = 0
    for _, m, v, nn, uv, f in parts:
        k = m["name"]; mat = GLASS if k in ("Lens", "Dot_Red") else RUBBER if k in ("Polymer_Black", "Rubber", "Grip_Stipple") else PAINT if k == "Polymer_Tan" else METAL
        col = recol.get(k) or {"Lens": "39505a", "Dot_Red": "a02010", "Gun_Steel_Bright": "6b6c68", "Gun_Dark": "0c0c0c", "Rubber": "161614", "Gun_Steel": "232422", "Anodized_Black": "1c1d1c", "Polymer_Black": "20211e", "Grip_Stipple": "1a1a18"}[k]
        V.append(fix(v)); N.append(nn); C.append(rgba(col, len(v))); M.append(np.full(len(v), mat)); F.append(f[:, ::-1] + n); n += len(v)
    save(name, *map(np.concatenate, (V, N, C, M, F)))
def mosin(d):
    parts, _ = glb(f"{d}/bolt_action_rifle_7_62.gltf"); at = Image.new("RGB", (2048, 1024)); V, N, T, F = [], [], [], []; n = 0; tx = {}
    import glob
    for i, k in enumerate(("bolt_action_rifle_7_62_accesories", "bolt_action_rifle_7_62")):
        g = [p for p in glob.glob(f"{d}/**/*diff*", recursive=True) if ("acces" in os.path.basename(p)) == (i == 0)]; at.paste(Image.open(g[0]).convert("RGB").resize((1024, 1024), Image.LANCZOS), (i * 1024, 0))
    for nm, m, v, nn, uv, f in parts:
        if "bullet" in nm: continue                                                                # cartucho suelto
        i = 0 if "acces" in m["name"] else 1; T.append(np.c_[(uv[:, 0] % 1 + i) / 2, uv[:, 1] % 1]); V.append(v); N.append(nn); F.append(f + n); n += len(v)
    V, N, T, F = map(np.concatenate, (V, N, T, F)); return V, N, T, F, at
if __name__ == "__main__":
    ak(); mg()
    bring("gun_rifle", sys.argv[1] + "/assault-rifle.glb", lambda v: np.c_[v[:, 0], v[:, 1] - .180, v[:, 2] + .05], {"Polymer_Tan": "33352a"})
    def fix(v): z = v[:, 2] + .165; y = v[:, 1] - .123; return np.c_[v[:, 0], np.where((y < .035) & (z < .02), .035 + (y - .035) * .72, y), np.where(z < -.06, -.06 + (z + .06) * .72, z)]
    bring("gun_sniper", sys.argv[1] + "/sniper-rifle.glb", fix, {"Polymer_Tan": "383d29"})
    V, N, T, F, at = mosin(sys.argv[2]); R = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]]); V, N = V @ R.T + [0, .010, .33], N @ R.T; at = Image.fromarray((np.asarray(at) * np.array([.55, .52, .50])).astype(np.uint8)); save("gun_mosin", V, N, rgba("ffffff", len(V)), np.zeros(len(V)), F[:, ::-1], T); at.save(f"{OUT}/gente/mosin.jpg", quality=88)
