"""Esculpidor por campos de distancia: une formas suaves, extrae la malla y hornea normales, oclusión y pesos."""
import numpy as np, struct, os
from scipy import ndimage as ni
from skimage.measure import marching_cubes
import fast_simplification as fs
OUT = os.path.join(os.path.dirname(__file__), "..", "assets")

# materiales (los interpreta el shader)
CLOTH, CAMO, SKIN, METAL, RUBBER, PAINT, WOOD, GLASS, STRAW, STONE, BURLAP, PLASTER, BARK, HAIR, EYE = range(15)

_r = np.random.default_rng(5)
_NV = ni.gaussian_filter(_r.normal(size=(48, 48, 48)), 1.0, mode="wrap").astype(np.float32)
_NV /= np.abs(_NV).max()
def noise(x, y, z):
    x, y, z = np.broadcast_arrays(x, y, z)
    return ni.map_coordinates(_NV, [np.mod(x, 48), np.mod(y, 48), np.mod(z, 48)], order=1, mode="grid-wrap").astype(np.float32)

def rot(rx=0, ry=0, rz=0):
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z

class Sculpt:
    def __init__(s, lo, hi, h):
        s.lo = np.array(lo, float); s.h = h
        s.n = np.ceil((np.array(hi) - s.lo) / h).astype(int) + 1
        s.d = np.full(s.n, 0.25, np.float32); s.pid = np.zeros(s.n, np.uint8); s.tab = [((.5, .5, .5), 0, "")]
        s.tag = ""
    def _grid(s, lo, hi):
        a = np.clip(np.floor((np.array(lo) - s.lo) / s.h).astype(int), 0, s.n); b = np.clip(np.ceil((np.array(hi) - s.lo) / s.h).astype(int) + 1, 0, s.n)
        if (b <= a).any(): return None, None
        ax = [(np.arange(a[i], b[i]) * s.h + s.lo[i]).astype(np.float32) for i in range(3)]
        return tuple(slice(a[i], b[i]) for i in range(3)), (ax[0][:, None, None], ax[1][None, :, None], ax[2][None, None, :])
    def add(s, fn, lo, hi, col=(.5, .5, .5), mat=0, k=0., op="u", fold=0., ff=(9, 9, 9), pad=.05):
        p = pad + k
        sl, P = s._grid(np.array(lo) - p, np.array(hi) + p)
        if sl is None: return
        dd = fn(*P)
        if fold: dd = dd - fold * (1 - 2 * np.abs(noise(P[0] * ff[0] + 7, P[1] * ff[1], P[2] * ff[2])) * 2.2)
        dd = np.broadcast_to(dd, s.d[sl].shape).astype(np.float32); d = s.d[sl]
        if op == "sub":
            s.d[sl] = np.maximum(d, -dd) if k == 0 else -s._sm(-d, dd, k); return
        s.tab.append((col if isinstance(col, tuple) else tuple(int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)), mat, s.tag)); i = len(s.tab) - 1
        pid = s.pid[sl]
        if op == "paint": pid[dd < 0] = i; return
        pid[dd < d] = i
        s.d[sl] = np.minimum(d, dd) if k == 0 else s._sm(d, dd, k)
    @staticmethod
    def _sm(a, b, k):
        h = np.clip(.5 + .5 * (a - b) / k, 0, 1); return a + (b - a) * h - k * h * (1 - h)
    # --- formas
    def ell(s, c, r, col="808080", mat=0, R=None, **kw):
        c = np.array(c, float); r = np.array(r, float)
        def f(x, y, z):
            x, y, z = x - c[0], y - c[1], z - c[2]
            if R is not None: x, y, z = (R[0, i] * x + R[1, i] * y + R[2, i] * z for i in range(3))
            k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2); k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2)
            return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        m = r if R is None else np.full(3, r.max())
        s.add(f, c - m, c + m, col, mat, **kw)
    def cap(s, a, b, ra, rb=None, col="808080", mat=0, sq=None, **kw):
        a = np.array(a, float); b = np.array(b, float); rb = ra if rb is None else rb; ab = b - a; L = max(ab @ ab, 1e-9)
        def f(x, y, z):
            x, y, z = x - a[0], y - a[1], z - a[2]
            t = np.clip((x * ab[0] + y * ab[1] + z * ab[2]) / L, 0, 1)
            x, y, z = x - t * ab[0], y - t * ab[1], z - t * ab[2]
            if sq: x, z = x / sq[0], z / sq[1]
            return np.sqrt(x * x + y * y + z * z) - (ra + (rb - ra) * t)
        m = max(ra, rb) * (max(sq) if sq else 1)
        s.add(f, np.minimum(a, b) - m, np.maximum(a, b) + m, col, mat, **kw)
    def box(s, c, half, r=.01, col="808080", mat=0, R=None, bend=0., **kw):
        c = np.array(c, float); q = np.array(half, float)
        def f(x, y, z):
            x, y, z = x - c[0], y - c[1], z - c[2]
            if R is not None: x, y, z = (R[0, i] * x + R[1, i] * y + R[2, i] * z for i in range(3))
            if bend: z = z + bend * x * x
            x, y, z = np.abs(x) - q[0] + r, np.abs(y) - q[1] + r, np.abs(z) - q[2] + r
            return np.sqrt(np.maximum(x, 0) ** 2 + np.maximum(y, 0) ** 2 + np.maximum(z, 0) ** 2) + np.minimum(np.maximum(x, np.maximum(y, z)), 0) - r
        m = q + abs(bend) * q[0] ** 2 if R is None else np.full(3, np.linalg.norm(q))
        s.add(f, c - m, c + m, col, mat, **kw)
    def cyl(s, a, b, r, col="808080", mat=0, rd=.003, r2=None, **kw):
        a = np.array(a, float); b = np.array(b, float); L = np.linalg.norm(b - a); u = (b - a) / L; r2 = r if r2 is None else r2
        def f(x, y, z):
            x, y, z = x - a[0], y - a[1], z - a[2]; t = x * u[0] + y * u[1] + z * u[2]
            rad = np.sqrt(np.maximum((x - t * u[0]) ** 2 + (y - t * u[1]) ** 2 + (z - t * u[2]) ** 2, 0))
            q = rad - (r + (r2 - r) * np.clip(t / L, 0, 1)) + rd; w = np.abs(t - L / 2) - L / 2 + rd
            return np.sqrt(np.maximum(q, 0) ** 2 + np.maximum(w, 0) ** 2) + np.minimum(np.maximum(q, w), 0) - rd
        m = max(r, r2); s.add(f, np.minimum(a, b) - m, np.maximum(a, b) + m, col, mat, **kw)
    def ring(s, c, R1, r, col="808080", mat=0, sx=1., sz=1., hy=None, tilt=0., **kw):
        """Aro horizontal elíptico; hy = media altura si es una banda."""
        c = np.array(c, float); hy = hy or r; ct, st = np.cos(tilt), np.sin(tilt)
        def f(x, y, z):
            x, y, z = x - c[0], y - c[1], z - c[2]; y, z = ct * y - st * z, st * y + ct * z
            q = np.abs(np.sqrt((x / sx) ** 2 + (z / sz) ** 2) - R1) * min(sx, sz) - r; w = np.abs(y) - hy
            return np.sqrt(np.maximum(q, 0) ** 2 + np.maximum(w, 0) ** 2) + np.minimum(np.maximum(q, w), 0) - .003
        m = np.array([R1 * sx + r, hy + abs(st) * R1, R1 * sz + r]) + .01; s.add(f, c - m, c + m, col, mat, **kw)
    # --- malla
    def mesh(s, tris, clean=True):
        if clean:                                  # descarta migas flotantes
            lab, n = ni.label(s.d < 0)
            if n > 1:
                sz = np.bincount(lab.ravel()); bad = np.isin(lab, np.where(sz < 30)[0]); s.d[bad] = s.h * .5
        v, f, _, _ = marching_cubes(s.d, 0)
        v = v.astype(np.float32); f = f.astype(np.int32)[:, ::-1]
        if len(f) > tris: v, f = fs.simplify(v, f, target_reduction=1 - tris / len(f), agg=4)
        g = [ni.map_coordinates(s.d, (v + np.eye(3)[i] * .7).T, order=1, mode="nearest") - ni.map_coordinates(s.d, (v - np.eye(3)[i] * .7).T, order=1, mode="nearest") for i in range(3)]
        n = np.stack(g, 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        ao = np.zeros(len(v))
        for t, w in ((.012, .3), (.03, .3), (.06, .25), (.11, .25)):
            dd = ni.map_coordinates(s.d, (v + n * t / s.h).T, order=1, mode="constant", cval=.25); ao += w * np.clip(dd / t, 0, 1)
        ids = s.pid[tuple(np.clip(np.round(v - n * .4).astype(int), 0, s.n - 1).T)]
        col = np.array([t[0] for t in s.tab])[ids]; mat = np.array([t[1] for t in s.tab])[ids]; tag = np.array([t[2] for t in s.tab])[ids]
        # orientación: Godot usa cara frontal horaria
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); flip = (fn * n[f].mean(1)).sum(1) > 0
        f[flip] = f[flip][:, ::-1]
        return dict(v=v * s.h + s.lo, n=n, c=col, ao=ao, m=mat, tag=tag, f=f)

def merge(ms):
    o = 0; r = {k: [] for k in ms[0]}
    for m in ms:
        for k in m: r[k].append(m[k] + o if k == "f" else m[k])
        o += len(m["v"])
    return {k: np.concatenate(v) for k, v in r.items()}

def save(name, m, bones=None, w=None):
    n = len(m["v"]); rgba = np.clip(np.concatenate([m["c"], m["ao"][:, None]], 1) * 255, 0, 255).astype(np.uint8)
    with open(os.path.join(OUT, name + ".msh"), "wb") as f:
        f.write(struct.pack("<III", n, len(m["f"]), 1 if bones is not None else 0))
        uv = np.stack([m["v"][:, 0], m["v"][:, 1]], 1); uv2 = np.stack([m["v"][:, 2], m["m"].astype(float)], 1)
        for a, t in ((m["v"], "<f4"), (m["n"], "<f4"), (rgba, "u1"), (uv, "<f4"), (uv2, "<f4"), (m["f"], "<i4")): f.write(a.astype(t).tobytes())
        if bones is not None: f.write(bones.astype("<i4").tobytes()); f.write(w.astype("<f4").tobytes())
    print(name, n, "vért", len(m["f"]), "tri", flush=True)
