"""Texturas propias, generadas y repetibles. Cada superficie: *_a (color + altura) y *_n (normal xy, rugosidad, oclusión)."""
import sys, os, io, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ni
from scipy.spatial import cKDTree
OUT = os.path.join(os.path.dirname(__file__), "..", "assets"); N = 1024
def rng(s): return np.random.default_rng(s)
def fft(seed, lo, hi, beta=1.6, an=(1, 1)):
    f = np.hypot(np.fft.fftfreq(N)[:, None] * N * an[0], np.fft.fftfreq(N)[None] * N * an[1]); a = np.where((f >= lo) & (f <= hi), np.maximum(f, 1) ** -beta, 0)
    v = np.fft.ifft2(np.fft.fft2(rng(seed).normal(size=(N, N))) * a).real; return (v - v.mean()) / v.std()
def mix(a, b, t): return np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]
def hx(s): return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def st(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(h): h = h - h.min(); return h / h.max()
def voronoi(seed, n):
    p = rng(seed).uniform(0, N, (n, 2)); t = cKDTree(p, boxsize=N); g = np.stack(np.mgrid[0:N, 0:N], -1).reshape(-1, 2).astype(float)
    d, i = t.query(g, k=2, workers=2); return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N)
def png(name, arr):
    b = io.BytesIO(); Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).save(b, "PNG"); open(os.path.join(OUT, name + ".dat"), "wb").write(b.getvalue())
def out(name, alb, h, rough, k=6.):
    h = norm(h); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k * 8; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k * 8
    z = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1); ao = np.clip(1 + (h - ni.gaussian_filter(h, 14, mode="wrap")) * 2.6, .25, 1)
    png(name + "_a", np.dstack([alb, h])); png(name + "_n", np.dstack([-gx * z * .5 + .5, -gy * z * .5 + .5, np.broadcast_to(rough, h.shape), ao])); print(name, flush=True)
def stamps(seed, n, ln, wd, cols, base, hbase, tip=1.0, bend=0):
    """Esparce hojas/briznas; las últimas quedan arriba."""
    r = rng(seed); im = Image.fromarray((base * 255).astype(np.uint8)); hi = Image.fromarray((norm(hbase) * 60).astype(np.uint8)); d = ImageDraw.Draw(im); dh = ImageDraw.Draw(hi)
    for i in range(n):
        x, y = r.uniform(0, N, 2); a = r.uniform(0, 6.283); L = r.uniform(*ln); W = r.uniform(*wd); c = cols[r.integers(len(cols))] * r.uniform(.65, 1.2) * (.55 + .45 * i / n)
        t = np.linspace(0, 1, 7); w = W * np.sin(np.pi * t ** (.75 if tip == 1 else .5)) ** .8 * (1 if tip == 1 else (1 - t * .8)); b = bend * r.uniform(-1, 1) * t * t * L
        px = np.concatenate([t * L, t[::-1] * L]); py = np.concatenate([w + b, (-w + b)[::-1]]); X = x + px * np.cos(a) - py * np.sin(a); Y = y + px * np.sin(a) + py * np.cos(a)
        hv = int(70 + 185 * i / n * r.uniform(.7, 1))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if X.max() + ox < 0 or X.min() + ox > N or Y.max() + oy < 0 or Y.min() + oy > N: continue
                P = list(zip(X + ox, Y + oy)); h2 = P[:7] + [(x + ox + tt * L * np.cos(a) - bb * np.sin(a), y + oy + tt * L * np.sin(a) + bb * np.cos(a)) for tt, bb in zip(t[::-1], b[::-1])]
                d.polygon(P, fill=tuple((np.clip(c, 0, 1) * 255).astype(int))); d.polygon(h2, fill=tuple((np.clip(c * 1.14, 0, 1) * 255).astype(int))); dh.polygon(P, fill=hv)
    return np.asarray(im) / 255., ni.gaussian_filter(np.asarray(hi) / 255., .8, mode="wrap")
def soil(seed, a="4a3524", b="7a5a3c"):
    n = fft(seed, 2, 200, 1.1); return mix(hx(a), hx(b), st(-1.8, 1.8, n)), n
def t_grass():
    b, n = soil(1, "2c2a16", "4a4726"); a, h = stamps(2, 15000, (22, 60), (1.6, 3.6), [hx(c) for c in ("5c7332", "6d823a", "4d6529", "7f8a45", "8d8a50", "567036")], b, n, tip=0, bend=.35)
    out("grass", a * (1 + .1 * fft(3, 1, 6)[..., None]), h, .88 - .1 * h, 3)
def t_dirt():
    b, n = soil(11, "6b4b31", "a17a52"); d1, d2, i = voronoi(12, 2600); r = rng(13).uniform(size=2600); e = st(0, 5, d2 - d1) * (r[i] > .72); peb = e * np.sqrt(np.clip(1 - (d1 / 15) ** 2, 0, 1))
    c = mix(hx("7d6a55"), hx("a5937c"), r[i]) * (.8 + .2 * e[..., None]); a = mix(b, c, st(.1, .4, peb)); h = n * .06 + fft(14, 20, 400, .7) * .035 + peb * .5
    out("dirt", a * (1 + .06 * fft(15, 1, 8)[..., None]), h, .93 - .12 * peb, 3.2)
def t_litter():
    b, n = soil(21, "2a2016", "4a3826"); a, h = stamps(22, 3800, (34, 82), (9, 19), [hx(c) for c in ("6b4a2a", "7d5a33", "5a3d24", "8a6a3e", "4d3a22", "6a6234", "566030")], b, n, bend=.2)
    out("litter", a * (1 + .1 * fft(23, 30, 300, .8)[..., None]), h, .85 - .1 * h, 3)
def t_concrete():
    n = fft(31, 1, 300, 1.3); f = fft(32, 60, 500, .3); a = mix(hx("8f8878"), hx("b9b19e"), st(-2, 2, n)); d1, d2, _ = voronoi(33, 26); w = 7 * fft(34, 3, 60, 1.2); cr = 1 - st(0, 2.6, np.abs(d2 - d1 + w)); 
    out("concrete", a * (1 - .5 * cr[..., None]) * (1 + .04 * f[..., None]), n * .05 + f * .03 - cr * .4, .82, 1.6)
def t_plaster():
    n = fft(41, 1, 200, 1.5); f = fft(42, 30, 400, .9); s = fft(43, 1, 12, 1.2, (.25, 1.6)); a = mix(hx("d9ccb0"), hx("f1e8d3"), st(-2, 1.6, n)); a = mix(a, hx("b09a78"), .35 * st(.8, 2.6, s)); ch = st(2.05, 2.25, n + .35 * f); a = mix(a, hx("a08262"), ch)
    out("plaster", a, n * .05 + f * .06 - ch * .3, .9, 1.5)
def t_bark():
    n = fft(51, 3, 200, 1.1, (.22, 1.6)); m = fft(52, 2, 60, 1.2); r = 1 - np.abs(n) / 2.5; a = mix(hx("35281d"), hx("8a745a"), st(.2, 1., r)); a = mix(a, hx("66743f"), .6 * st(.5, 1.7, m)); out("bark", a, r + .06 * fft(53, 40, 400, .6), .92, 4)
def t_rock():
    n = fft(61, 1, 300, 1.5); d1, d2, _ = voronoi(62, 60); w = 14 * fft(63, 2, 80, 1.3); cr = 1 - st(0, 9, np.abs(d2 - d1 + w)); m = fft(64, 1, 40, 1.4); a = mix(hx("54544c"), hx("9a988b"), st(-1.8, 1.8, n + .4 * fft(65, 60, 400, .5))); a = mix(a, hx("55653a"), .75 * st(.7, 1.6, m)); a *= 1 - .45 * cr[..., None]
    out("rock", a, n * .16 - cr * .3 + .025 * fft(66, 50, 400, .4), .86, 3.5)
def t_wood():
    w = fft(71, 1, 14, 1.4, (.15, 1)); g = fft(72, 8, 400, .7, (.05, 1)); y, x = np.mgrid[0:N, 0:N]; pl = (x // 256); gap = 1 - st(1, 6, np.minimum(x % 256, 255 - x % 256)); tone = np.array([.9, 1.06, .97, 1.12])[pl]
    r = .5 + .5 * np.sin(x / 11 + w * 3 + pl * 2); a = mix(hx("4c3421"), hx("9a7348"), np.clip(.45 + .22 * r + .14 * g, 0, 1)) * tone[..., None] * (1 - .75 * gap[..., None]); out("wood", a, .1 * r + .06 * g - gap, .78, 1.8)
def t_clay():
    n = fft(81, 1, 200, 1.3); f = fft(82, 40, 400, .5); m = fft(83, 2, 60, 1.2); a = mix(hx("7c3a22"), hx("c0693f"), st(-2, 2, n)); a = mix(a, hx("4b4632"), .6 * st(.9, 2.1, m)); out("clay", a * (1 + .05 * f[..., None]), n * .05 + f * .04, .85, 1.3)
def t_fabric():
    y, x = np.mgrid[0:N, 0:N] * (2 * np.pi / 8); w = np.maximum(np.sin(x) * .5 + .5 * np.sign(np.sin(y / 2)) * .5, np.sin(y) * .5) + .08 * fft(91, 60, 500, .3); n = fft(92, 2, 120, 1.2); a = np.repeat((.82 + .12 * norm(w) + .035 * n)[..., None], 3, 2); out("fabric", a, w, .92, .9)

# --- hojas con transparencia
def leafimg(fn, name, size=1024):
    im = Image.new("RGBA", (size, size), (70, 95, 40, 0)); d = ImageDraw.Draw(im); fn(d, size); a = np.asarray(im).astype(float) / 255; m = a[..., 3] > .5
    i = ni.distance_transform_edt(~m, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][i[0], i[1]]                    # sangra el color bajo el alfa
    png(name, np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)) / 255.)
    print(name, flush=True)
def leaf(d, x, y, a, L, W, c, r, vein=True, pw=.8, notch=0):
    t = np.linspace(0, 1, 18); w = W * np.sin(np.pi * t ** pw) ** .85; ca, sa = np.cos(a), np.sin(a); q = lambda u, v: (x + u * ca - v * sa, y + u * sa + v * ca); f = lambda k: tuple((np.clip(c * k, 0, 1) * 255).astype(int)) + (255,)
    d.polygon([q(u * L, v) for u, v in zip(t, w)] + [q(u * L, 0) for u in t[::-1]], fill=f(1.1)); d.polygon([q(u * L, -v) for u, v in zip(t, w)] + [q(u * L, 0) for u in t[::-1]], fill=f(.86))
    if vein:
        for u in np.linspace(.12, .85, max(4, int(L / 26))):
            v = W * np.sin(np.pi * u ** pw) ** .85 * .85
            for s in (1, -1): d.line([q(u * L, 0), q(min(u + .12, 1) * L, s * v)], fill=f(.74 if s > 0 else 1.0), width=2)
        d.line([q(0, 0), q(L * .97, 0)], fill=f(1.35), width=4)
def twig(seed, n, L, W, cols, berries=0):
    def g(d, S):
        r = rng(seed)
        for b in range(6):
            a = -np.pi / 2 + (b - 2.5) * .42; d.line([(S / 2, S * .97), (S / 2 + np.cos(a) * S * .43, S * .97 + np.sin(a) * S * .8)], fill=(70, 52, 34, 255), width=9)
        for i in range(n):
            b = r.integers(6); a = -np.pi / 2 + (b - 2.5) * .42; t = .15 + .85 * (i / n); x = S / 2 + np.cos(a) * S * .40 * t; y = S * .97 + np.sin(a) * S * .74 * t
            leaf(d, x, y, a + r.choice([-1, 1]) * r.uniform(.2, 1.25), S * r.uniform(*L), S * r.uniform(*W), hx(cols[r.integers(len(cols))]) * r.uniform(.7, 1.15), r)
            if berries and r.random() < berries:
                for _ in range(4): q = r.normal(0, 13, 2); cc = [(176, 34, 24, 255), (196, 62, 28, 255), (120, 130, 45, 255)][r.integers(3)]; d.ellipse([x + q[0] - 14, y + q[1] - 14, x + q[0] + 14, y + q[1] + 14], fill=cc); d.ellipse([x + q[0] - 7, y + q[1] - 9, x + q[0], y + q[1] - 3], fill=(236, 150, 120, 255))
    return g
def frond(d, S):
    r = rng(5); d.line([(S / 2, S), (S / 2, 20)], fill=(120, 128, 66, 255), width=12)
    for i in range(64):
        t = i / 63; y = S * (.985 - .95 * t); L = S * .47 * np.sin(np.pi * (.12 + .84 * t)) ** .7
        for s in (0, 1): leaf(d, S / 2, y, (-.75 - .3 * t) if s else (np.pi + .75 + .3 * t), L * r.uniform(.88, 1.03), S * .0115, hx("6a8a3c") * r.uniform(.7, 1.15), r, False, .6)
def banana(d, S):
    leaf(d, S / 2, S * .995, -np.pi / 2, S * .98, S * .27, hx("6f9a3a"), rng(1), True, .85); r = rng(8)
    for i in range(17):
        s = r.choice([-1, 1]); y = S * r.uniform(.12, .88); d.polygon([(S / 2 + s * S * r.uniform(.05, .13), y), (S / 2 + s * S * .34, y - S * .10), (S / 2 + s * S * .34, y - S * r.uniform(.06, .085))], fill=(0, 0, 0, 0))
    d.line([(S / 2, S), (S / 2, 20)], fill=(168, 186, 96, 255), width=16)
def fern(d, S):
    r = rng(9); d.line([(S / 2, S), (S / 2, 30)], fill=(92, 84, 46, 255), width=8)
    for i in range(26):
        t = i / 25; y = S * (.96 - .92 * t); L = S * .36 * (1 - t) ** .8 + 14
        for s in (1, -1):
            a = -.45 if s > 0 else np.pi + .45
            for j in range(9): u = (j + .5) / 9; x2 = S / 2 + np.cos(a) * L * u; y2 = y + np.sin(a) * L * u; [leaf(d, x2, y2, a + q, S * .036 * (1.15 - u) + 7, S * .009 + 2, hx("5f8a38") * r.uniform(.75, 1.15), r, False) for q in (.95, -.95)]
def frail(d, S):
    leaf(d, S / 2, S * .995, -np.pi / 2, S * .98, S * .2, hx("a9b293"), rng(3), False, .9); d.line([(S / 2, S), (S / 2, 30)], fill=(214, 216, 190, 255), width=10)
    r = rng(4); [d.line([(S / 2 + s * S * .18 * r.random(), y), (S / 2 + s * S * .18 * r.random(), y - 26)], fill=(196, 202, 176, 255), width=3) for y in range(120, S - 60, 14) for s in (-1, 1)]
def paja(d, S): d.polygon([(S * .32, S), (S * .68, S), (S * .54, 10), (S * .5, 0)], fill=(176, 158, 92, 255)); d.line([(S / 2, S), (S / 2, 20)], fill=(214, 198, 132, 255), width=24)
F = {"leaf_frail": lambda: leafimg(frail, "leaf_frail"), "leaf_paja": lambda: leafimg(paja, "leaf_paja"), "leaf_tree": lambda: leafimg(twig(1, 230, (.075, .125), (.02, .031), ["47682c", "587a33", "3c5a27", "6b8a3c"]), "leaf_tree"), "leaf_coffee": lambda: leafimg(twig(4, 84, (.17, .25), (.045, .065), ["2f5524", "3d682b", "264a20", "527a33"], .5), "leaf_coffee"),
     "leaf_palm": lambda: leafimg(frond, "leaf_palm"), "leaf_banana": lambda: leafimg(banana, "leaf_banana"), "leaf_fern": lambda: leafimg(fern, "leaf_fern")}
for n in ("grass", "dirt", "litter", "concrete", "plaster", "bark", "rock", "wood", "clay", "fabric"): F[n] = globals()["t_" + n]
if __name__ == "__main__":
    for n in sys.argv[1:]: F[n]()
