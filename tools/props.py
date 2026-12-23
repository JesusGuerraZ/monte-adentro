"""Objetos, vehículos y vegetación."""
import sys, numpy as np
from sculpt import *
def g(seed): return np.random.default_rng(seed)
def rock():
    s = Sculpt((-.8, -.15, -.75), (.95, 1.15, .85), .016); r = g(1)
    for c, q in (((0, .42, 0), (.6, .55, .5)), ((-.3, .28, .2), (.38, .36, .34)), ((.42, .2, .3), (.34, .28, .32)), ((.2, .66, -.12), (.36, .3, .32))): s.ell(c, q, "808078", STONE, R=rot(*r.uniform(-.6, .6, 3)), k=.07, fold=.055, ff=(2.2, 2.6, 2.2))
    for i in range(16):
        n = r.normal(size=3); n[1] = abs(n[1]); n /= np.linalg.norm(n); o = n * r.uniform(.44, .6) + [0, .38, 0]
        s.add(lambda x, y, z, n=n, o=o: -((x - o[0]) * n[0] + (y - o[1]) * n[1] + (z - o[2]) * n[2]), (-.8, -.15, -.75), (.95, 1.15, .85), op="sub", k=.03)
    s.d += .012 * noise(*[a * 9 for a in np.meshgrid(*[np.arange(n) * s.h for n in s.n], indexing="ij")]); return s.mesh(7000)
def pebble():
    s = Sculpt((-.8, -.15, -.75), (.8, 1.0, .75), .06); s.ell((0, .4, 0), (.62, .5, .54), "808078", STONE, fold=.09, ff=(1.6, 1.9, 1.6)); return s.mesh(260)
def log():
    s = Sculpt((-.6, -.1, -.95), (.6, .95, .95), .015)
    s.cap((0, .33, -.95), (0, .35, .95), .31, .27, "808080", BARK, fold=.03, ff=(9, 9, 1.6)); s.cap((.18, .5, .25), (.42, .85, .42), .075, .05, "808080", BARK, k=.06, fold=.01, ff=(20, 20, 6)); s.cap((-.15, .5, -.4), (-.38, .72, -.5), .06, .045, "808080", BARK, k=.05)
    for z in (-1, 1): s.box((0, .3, z * .98), (.7, .7, .2), .001, op="sub"); s.ell((0, .34, z * .78), (.235, .235, .03), "c39a66", WOOD, k=.01)
    r = g(4)
    for i in range(8): a = r.uniform(-1, 1); s.ell((np.sin(a) * .3, .33 + np.cos(a) * .3, r.uniform(-.7, .7)), (.11, .035, .15), "4f6a2c", CLOTH, R=rot(0, 0, -a), k=.03, fold=.02, ff=(14, 14, 14))
    return s.mesh(9000)
def sacks():
    s = Sculpt((-.82, -.05, -.8), (.82, 1.2, .8), .0135); r = g(2)
    for i, (x, y, z, a) in enumerate([(-.36, .17, -.33, .05), (.36, .17, -.35, -.06), (-.35, .17, .33, -.04), (.37, .17, .34, .08), (0, .47, -.3, 1.52), (.04, .47, .3, 1.62), (.02, .76, 0, .2)]):
        R = rot(r.uniform(-.05, .05), a, r.uniform(-.05, .05)); c = np.array([x, y, z]); col = ("b8975f", "c4a56c", "ae8c56")[i % 3]
        s.box(c, (.35, .15, .24), .135, col, BURLAP, R=R, fold=.026, ff=(5, 9, 5))
        for sx in (-1, 1):
            for sz in (-1, 1): q = c + R @ np.array([sx * .33, .0, sz * .2]); s.cap(q, q + R @ np.array([sx * .06, .02, sz * .04]), .035, .022, col, BURLAP, k=.04)
        s.box(c + R @ np.array([0, .15, 0]), (.12, .03, .075), .01, "5c2a1c", BURLAP, R=R, op="paint")
    return s.mesh(9000)
def crates():
    s = Sculpt((-.75, -.03, -.7), (.75, 1.2, .7), .0135)
    def crate(c, h, a):
        R = rot(0, a, 0); c = np.array(c); s.box(c, (h[0] - .02, h[1] - .02, h[2] - .02), .004, "8a6a45", WOOD, R=R); n = 4
        for i in range(n):
            y = -h[1] + (i + .5) * 2 * h[1] / n
            for z in (-1, 1): s.box(c + R @ np.array([0, y, z * h[2]]), (h[0], h[1] / n - .009, .014), .005, "b58c5c", WOOD, R=R)
            for x in (-1, 1): s.box(c + R @ np.array([x * h[0], y, 0]), (.014, h[1] / n - .009, h[2]), .005, "a88052", WOOD, R=R)
            s.box(c + R @ np.array([0, h[1], -h[2] + (i + .5) * 2 * h[2] / n]), (h[0], .014, h[2] / n - .008), .005, "bd9566", WOOD, R=R)
        for x in (-1, 1):
            for z in (-1, 1): s.box(c + R @ np.array([x * (h[0] - .03), 0, z * (h[2] + .012)]), (.042, h[1], .016), .005, "7c5b39", WOOD, R=R); s.box(c + R @ np.array([x * (h[0] + .012), 0, z * (h[2] - .03)]), (.016, h[1], .042), .005, "7c5b39", WOOD, R=R)
    crate((0, .36, 0), (.6, .34, .52), .06); crate((-.06, .94, .02), (.36, .215, .33), .4); return s.mesh(9000)
def fence():
    s = Sculpt((-.85, -.05, -.16), (.85, 1.25, .16), .0095)
    for x in (-.72, .02): s.box((x, .54, 0), (.05, .58, .045), .014, "8a7052", WOOD, fold=.007, ff=(14, 5, 14))
    for y, a in ((.38, .015), (.68, -.02), (.98, .01)): s.box((0, y, .055), (.77, .052, .015), .008, "e4dcc6", PAINT, R=rot(0, 0, a), fold=.004, ff=(4, 20, 20))
    return s.mesh(5000)
def tank():
    s = Sculpt((-.8, -.03, -.8), (.8, 3.1, .8), .019)
    for x in (-1, 1):
        for z in (-1, 1): s.box((x * .5, .8, z * .5), (.055, .82, .055), .012, "76583a", WOOD); 
        s.box((x * .5, .75, 0), (.028, .045, .74), .01, "6a4e33", WOOD, R=rot(.9)); s.box((0, .75, x * .5), (.74, .045, .028), .01, "6a4e33", WOOD, R=rot(0, 0, .9))
    for i in range(6): s.box((-.6 + i * .24, 1.64, 0), (.112, .025, .7), .008, "8a6845", WOOD)
    s.cyl((0, 1.68, 0), (0, 2.72, 0), .55, "24364f", PAINT, rd=.05, r2=.52); [s.ring((0, 1.85 + i * .2, 0), .553 - i * .006, .012, "24364f", PAINT, k=.02) for i in range(5)]; s.cyl((0, 2.7, 0), (0, 2.84, 0), .5, "24364f", PAINT, rd=.04, r2=.3, k=.05); s.cyl((0, 2.82, 0), (0, 2.9, 0), .2, "1b2a40", PAINT, rd=.02)
    s.cap((.54, 1.8, 0), (.62, 1.8, 0), .02, .02, "8a8a80", METAL); s.cap((.62, 1.8, 0), (.62, .05, 0), .02, .02, "8a8a80", METAL); return s.mesh(12000)
def jeep():
    s = Sculpt((-1.55, -.03, -.92), (1.65, 2.12, .92), .0165); red = "8e2219"; k = "151513"; cr = "d3c7a4"
    s.box((.25, .74, 0), (1.12, .26, .62), .06, red, PAINT); s.box((-.92, .86, 0), (.5, .2, .46), .07, red, PAINT, k=.03); s.box((.62, .98, 0), (.72, .24, .52), .02, op="sub"); s.box((.28, .98, 0), (.3, .27, .9), .16, op="sub", k=.02)
    s.box((-1.4, .8, 0), (.03, .23, .46), .03, red, PAINT)
    for i in range(7): s.box((-1.43, .82, -.18 + i * .06), (.03, .13, .016), .012, "120f0d", RUBBER)
    for z in (-1, 1):
        s.cyl((-1.4, .88, z * .33), (-1.455, .88, z * .33), .09, "c9c4b4", METAL, rd=.02); s.ell((-1.45, .88, z * .33), (.035, .076, .076), "e9e3c8", GLASS)
        s.box((-.98, .78, z * .64), (.44, .028, .16), .025, red, PAINT, k=.03); s.box((-.55, .62, z * .64), (.03, .17, .14), .02, red, PAINT, R=rot(0, 0, -.5), k=.03); s.box((1.02, .82, z * .66), (.36, .03, .1), .025, red, PAINT, k=.03)
        s.box((.2, .42, z * .68), (.5, .025, .08), .015, k, METAL)
        for x in (-.98, 1.0):
            s.cyl((x, .37, z * .5), (x, .37, z * .74), .37, "171614", RUBBER, rd=.06); s.cyl((x, .37, z * .7), (x, .37, z * .76), .21, op="sub", rd=.01); s.cyl((x, .37, z * .52), (x, .37, z * .715), .2, cr, PAINT, rd=.02); s.cyl((x, .37, z * .7), (x, .37, z * .75), .06, "9a9484", METAL, rd=.015)
            for i in range(22): a = i / 22 * 6.283; s.box((x + np.sin(a) * .372, .37 + np.cos(a) * .372, z * .62), (.022, .014, .115), .004, "121110", RUBBER, R=rot(0, 0, -a))
    s.box((-1.5, .5, 0), (.035, .06, .72), .02, "b9b3a2", METAL); s.box((1.4, .5, 0), (.03, .05, .6), .02, "b9b3a2", METAL)
    R = rot(0, 0, .18)
    s.box((-.34, 1.27, 0), (.022, .3, .56), .012, k, PAINT, R=R); s.box((-.34, 1.28, 0), (.05, .24, .5), .02, op="sub", R=R); s.box((-.34, 1.28, 0), (.005, .25, .51), .002, "8fa5a4", GLASS, R=R); s.box((-.34, 1.28, 0), (.02, .25, .014), .005, k, PAINT, R=R)
    for z in (-1, 1): s.cap((-.42, 1.55, z * .53), (1.3, 1.6, z * .53), .017, .017, k, METAL); s.cap((1.3, .95, z * .53), (1.3, 1.6, z * .53), .017, .017, k, METAL); s.box((-.05, .86, z * .25), (.2, .07, .19), .05, "3a2a1c", RUBBER); s.box((.17, 1.07, z * .25), (.05, .2, .19), .045, "3a2a1c", RUBBER, R=rot(0, 0, -.15))
    s.box((.45, 1.67, 0), (.98, .03, .62), .028, "bcae88", CLOTH, fold=.03, ff=(3, 3, 3)); s.ring((0, 0, 0), .001, .001)
    s.cyl((-.2, 1.1, .25), (-.235, 1.16, .25), .01, k, METAL); r = g(3)
    for i in range(5): c = np.array([.62 + (i % 3) * .3, .98 + (i // 3) * .24, (-.2, .22, 0, -.1, .15)[i]]); s.box(c, (.2, .13, .3), .115, ("b8975f", "c4a56c")[i % 2], BURLAP, R=rot(0, r.uniform(-.2, .2), 0), fold=.025, ff=(5, 9, 5))
    s.box((-.92, 1.07, 0), (.42, .02, .39), .02, "1f2f57", PAINT); s.box((-.92, 1.09, 0), (.3, .02, .06), .01, "d9b23a", PAINT); return s.mesh(30000)
def heli():
    s = Sculpt((-1.75, -.05, -8.6), (1.75, 3.9, 4.6), .036); c = "3a4430"; k = "151714"; P = PAINT
    s.box((0, 1.5, .5), (1.12, .86, 2.4), .42, c, P); s.ell((0, 1.38, 2.75), (1.06, .82, 1.55), c, P, k=.35); s.box((0, 2.55, -.3), (.82, .42, 2.0), .32, c, P, k=.2); s.cap((0, 2.0, -1.6), (0, 2.15, -7.3), .62, .2, c, P, k=.4, sq=(.85, .9))
    s.box((0, 3.0, -7.7), (.07, 1.05, .42), .06, c, P, R=rot(-.42), k=.1); s.box((0, 2.1, -7.5), (1.35, .045, .36), .04, c, P, k=.05)
    for x in (-1, 1):
        s.box((x * 1.06, 1.62, .1), (.1, .62, .92), .08, "0d0e0c", RUBBER); s.box((x * 1.12, 1.6, -1.45), (.045, .6, .55), .06, c, P); s.box((x * 1.16, 1.78, -1.45), (.03, .24, .3), .05, "20303a", GLASS)
        s.box((x * .53, 1.78, 3.25), (.42, .36, .62), .16, "20303a", GLASS, R=rot(-.62, x * .2)); s.box((x * 1.0, 1.72, 2.2), (.09, .34, .42), .08, "20303a", GLASS)
        s.cap((x * .72, 2.72, 1.0), (x * .72, 2.72, -1.5), .33, .28, c, P, k=.08); s.cyl((x * .72, 2.72, 1.25), (x * .72, 2.72, 1.4), .22, "0d0e0c", METAL); s.cyl((x * .8, 2.76, -1.7), (x * .95, 2.8, -2.1), .2, "2a2620", METAL)
        s.cyl((x * 1.2, .34, 1.5), (x * 1.42, .34, 1.5), .34, "171614", RUBBER, rd=.08); s.cyl((x * 1.18, .34, 1.5), (x * 1.45, .34, 1.5), .15, "5a5c50", METAL); s.cap((x * 1.0, 1.0, .9), (x * 1.24, .38, 1.5), .08, .07, "2c3126", METAL); s.cap((x * 1.05, 1.5, 1.45), (x * 1.24, .5, 1.5), .06, .06, "2c3126", METAL)
        s.box((x * 1.13, .72, -.4), (.03, .06, 1.6), .02, k, P)
    s.box((0, 1.98, 3.25), (.035, .36, .75), .03, c, P, R=rot(-.62)); s.cap((0, 1.6, -5.6), (0, .45, -5.9), .06, .05, "2c3126", METAL); s.cyl((-.08, .28, -5.9), (.08, .28, -5.9), .26, "171614", RUBBER, rd=.06)
    s.cyl((0, 2.8, 0), (0, 3.42, 0), .16, k, METAL, r2=.12); s.ell((0, 3.4, 0), (.42, .13, .42), k, METAL, k=.05)
    for z in np.arange(-4.6, 2.6, .9): s.ring((0, 0, 0), .001, .001)
    for x in (-1, 1): s.box((x * .6, 2.12, -3.6), (.25, .16, .16), .01, "c9bf98", P, op="paint")
    return s.mesh(30000)
def mine():
    s = Sculpt((-.26, -.02, -.26), (.75, 1.0, .75), .011); s.cyl((0, 0, 0), (0, .07, 0), .2, "5d5a34", PAINT, rd=.02); s.ring((0, .072, 0), .13, .008, "4a4729", PAINT); s.cyl((0, .06, 0), (0, .105, 0), .055, "8e2219", PAINT, rd=.01)
    s.cap((.5, 0, .5), (.5, .86, .5), .014, .014, "cfc6ac", WOOD); s.box((.62, .74, .5), (.12, .085, .005), .003, "b52a1c", CLOTH, fold=.012, ff=(6, 6, 6)); return s.mesh(3000)

def drum():
    s = Sculpt((-.72, -.03, -.72), (.72, 1.0, .72), .0135); r = g(5)
    for x, z, c in ((-.3, -.28, "1f4a86"), (.32, -.26, "1f4a86"), (.02, .3, "8a2a1c")):
        s.cyl((x, 0, z), (x, .88, z), .29, c, PAINT, rd=.03)
        for y in (.3, .58): s.ring((x, y, z), .292, .014, c, PAINT, k=.02)
        s.cyl((x, .84, z), (x, .92, z), .26, op="sub"); s.cyl((x + .13, .8, z), (x + .13, .87, z), .035, "b9b3a2", METAL)
    return s.mesh(7000)
def lab():
    s = Sculpt((-.75, -.03, -.55), (.75, 1.5, .55), .0125)
    s.box((0, .78, 0), (.7, .03, .46), .01, "8a6845", WOOD)
    for x in (-1, 1):
        for z in (-1, 1): s.box((x * .62, .38, z * .38), (.035, .39, .035), .008, "6a4e33", WOOD)
    s.cyl((-.4, .81, 0), (-.4, 1.08, 0), .2, "8f9494", METAL, rd=.02); s.cyl((-.4, 1.0, 0), (-.4, 1.12, 0), .17, op="sub"); s.box((.12, .9, -.1), (.17, .1, .13), .01, "c9c4b4", PAINT); s.box((.42, .88, .15), (.12, .07, .2), .03, "e8e4d8", BURLAP, fold=.012, ff=(9, 9, 9)); s.box((.42, 1.0, .12), (.11, .06, .18), .03, "ddd8ca", BURLAP, fold=.012, ff=(9, 9, 9))
    s.cyl((.1, .81, .22), (.1, 1.02, .22), .055, "9db8b4", GLASS); s.cyl((.1, 1.0, .22), (.1, 1.1, .22), .025, "9db8b4", GLASS); s.cyl((-.05, 0, .1), (-.05, .42, .1), .2, "a23a22", PAINT, rd=.05); s.cap((-.05, .45, .1), (-.35, .82, .05), .015, .015, "1b1b18", RUBBER)
    return s.mesh(8000)
def radio():
    s = Sculpt((-.6, -.03, -.5), (.6, 2.6, .5), .0145); s.box((0, .42, 0), (.5, .4, .32), .02, "4a5238", PAINT); s.box((0, .55, .32), (.4, .2, .02), .01, "1c1e18", RUBBER)
    for i in range(4): s.cyl((-.28 + i * .18, .5, .32), (-.28 + i * .18, .5, .36), .035, "c9c4b4", METAL)
    s.box((-.18, .64, .335), (.14, .05, .01), .004, "d08a2a", GLASS); s.cap((.38, .8, -.1), (.38, 2.5, -.1), .013, .006, "23241f", METAL); s.box((-.15, .88, 0), (.2, .05, .15), .02, "2a2c24", RUBBER); return s.mesh(6000)

# --- vegetación: tronco como tubos y follaje en tarjetas con normales esféricas
def tube(pts, rad, seg=10, wob=.12, seed=0, col=(.5, .5, .5)):
    pts = np.array(pts, float); n = len(pts); V = []; NN = []; F_ = []; r = g(seed)
    for i in range(n):
        t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, [.13, .2, 1]); a /= np.linalg.norm(a); b = np.cross(t, a)
        for j in range(seg): q = j / seg * 6.2832; o = a * np.cos(q) + b * np.sin(q); V.append(pts[i] + o * rad[i] * (1 + wob * r.uniform(-1, 1))); NN.append(o)
    for i in range(n - 1):
        for j in range(seg): A_, B_, C_, D_ = i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j; F_ += [[A_, B_, C_], [A_, C_, D_]]
    V = np.array(V); NN = np.array(NN); F_ = np.array(F_, np.int32); fn = np.cross(V[F_[:, 1]] - V[F_[:, 0]], V[F_[:, 2]] - V[F_[:, 0]]); fl = (fn * NN[F_].mean(1)).sum(1) > 0; F_[fl] = F_[fl][:, ::-1]
    return dict(v=V, n=NN, c=np.tile(col, (len(V), 1)).astype(float), ao=np.ones(len(V)), m=np.full(len(V), BARK), tag=np.array([""] * len(V)), f=F_)
def cards(q):
    """q: lista de (base, dirección, ancho, largo, giro, curvatura, tinte, centro, ao)"""
    V, N_, U, C_, A_, F_ = [], [], [], [], [], []
    for b, d, w, l, tw, cv, tint, ctr, ao in q:
        d = np.array(d, float); d /= np.linalg.norm(d); a = np.cross(d, [.1, 1, .05]); a /= max(np.linalg.norm(a), 1e-3); nn = np.cross(a, d); a = a * np.cos(tw) + nn * np.sin(tw); nn = np.cross(a, d); o = len(V); ns = 3 if cv else 1
        for i in range(ns + 1):
            t = i / ns; p = np.array(b) + d * l * t - np.array([0, 1, 0]) * cv * t * t * l
            for sx in (-1, 1):
                pp = p + a * w * .5 * sx; V.append(pp); U.append([(sx + 1) / 2, 1 - t]); nr = (pp - ctr) if ctr is not None else nn * np.sign(nn[1] + 1e-6); nr = nr / max(np.linalg.norm(nr), 1e-3) + [0, .35, 0]; N_.append(nr / np.linalg.norm(nr)); C_.append(tint); A_.append(ao)
        for i in range(ns): k = o + i * 2; F_ += [[k, k + 1, k + 3], [k, k + 3, k + 2]]
    return dict(v=np.array(V), n=np.array(N_), uv=np.array(U), c=np.array(C_), ao=np.array(A_), f=np.array(F_, np.int32))
def save_cards(name, m):
    n = len(m["v"]); rgba = np.clip(np.concatenate([m["c"] * .5, m["ao"][:, None]], 1) * 255, 0, 255).astype(np.uint8)
    with open(os.path.join(OUT, name + ".msh"), "wb") as f:
        f.write(struct.pack("<III", n, len(m["f"]), 0))
        for a, t in ((m["v"], "<f4"), (m["n"], "<f4"), (rgba, "u1"), (m["uv"], "<f4"), (np.zeros((n, 2)), "<f4"), (m["f"], "<i4")): f.write(a.astype(t).tobytes())
    print(name, n, flush=True)
def blob(r, ctr, rad, n, size, ctree, q, warm=0):
    for i in range(n):
        u = r.normal(size=3); u /= np.linalg.norm(u); u[1] = u[1] if u[1] > -.35 else -u[1] * .4; k = r.uniform(.35, 1) ** .5; p = np.array(ctr) + u * rad * k * .72; d = u + r.normal(size=3) * .55 + [0, .1, 0]; t = r.uniform(.8, 1.25)
        q.append((p, d, size * r.uniform(.8, 1.2), size * r.uniform(.85, 1.25), r.uniform(-1.5, 1.5), 0, (t * (1 + warm * r.random()), t, t * .92), np.array(ctree), .35 + .65 * k * np.clip(.65 + .5 * u[1], .4, 1)))
def tree(seed, H=4.0, light=False):
    r = g(seed); top = np.array([r.uniform(-.3, .3), H * .72, r.uniform(-.3, .3)]); T = [np.array([0, -.2, 0]), np.array([.03, .4, .02]), top * [.3, .45, .4], top * [.75, .75, .8], top]; ms = [tube(T, [.34, .22, .17, .14, .09], 12 if not light else 7, .08, seed)]; q = []; cen = np.array([0, H * .92, 0])
    if not light:
        for i in range(5): a = i * 1.257 + r.uniform(-.3, .3); ms.append(tube([(np.sin(a) * .1, .55, np.cos(a) * .1), (np.sin(a) * .3, .16, np.cos(a) * .3), (np.sin(a) * .62, -.12, np.cos(a) * .62)], [.05, .095, .04], 6, .1, i))
    for i in range(7 if not light else 5):
        a = i * 2.4 + r.uniform(-.3, .3); R = r.uniform(.75, 1.35) if i else 0; c = np.array([np.sin(a) * R, H * r.uniform(.8, 1.05) if i else H * 1.12, np.cos(a) * R]); j = T[2] + (top - T[2]) * r.uniform(.3, 1)
        if not light: ms.append(tube([j, (j + c) / 2 + [0, -.12, 0], c], [.075, .05, .02], 6, .1, i))
        blob(r, c, r.uniform(.8, 1.1), 46 if not light else 15, .92 if not light else 1.5, cen, q, .12)
    return merge(ms), cards(q)
def palm():
    H = 6.4; T = [np.array([.05 * np.sin(i * .5), -.2 + i * (H + .2) / 12, .04 * i / 3]) for i in range(13)]; m = tube(T, [.19] + [.135 - .004 * i for i in range(12)], 12, .03, 2); rg = [tube([T[i] * .5 + T[i + 1] * .5 - [0, .015, 0], T[i] * .5 + T[i + 1] * .5 + [0, .015, 0]], [.142 - .004 * i] * 2, 12, 0, 0, (.3, .28, .24)) for i in range(12)]; m["c"][:] = (.86, .84, .78); q = []; r = g(3)
    for i in range(20): a = i * 2.4; e = .95 - i * .058; q.append((T[-1], (np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)), .95, 2.35 * r.uniform(.88, 1.05), r.uniform(-.25, .25), .52, (r.uniform(.8, 1.15),) * 3, None, .95 - .02 * i))
    for i in range(5): a = i * 1.3; q.append((T[-1] - [0, .1, 0], (np.sin(a) * .5, -.75, np.cos(a) * .5), .7, 1.5, 0, .2, (1.25, .95, .6), None, .7))
    return merge([m] + rg), cards(q)
def bananat():
    q = []; ms = []; r = g(6)
    for j, (x, z, H) in enumerate(((0, 0, 1.25), (.32, .2, .8))):
        ms.append(tube([(x, -.1, z), (x, H * .5, z), (x, H, z)], [.13, .11, .07], 10, .04, j, (.62, .66, .36)))
        for i in range(9 if j == 0 else 6): a = i * 2.4 + j; e = 1.15 - i * .11; q.append(((x, H * .95, z), (np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)), .62, r.uniform(1.2, 1.55) * (1 if j == 0 else .75), r.uniform(-.2, .2), .5, (r.uniform(.8, 1.1),) * 3, None, .95 - .04 * i))
    s = Sculpt((-.05, .5, .05), (.45, 1.15, .5), .011)
    for i in range(5):
        for k in range(7): a = k * .9 + i; c = np.array([.2 + np.sin(a) * .075, .62 + i * .085, .26 + np.cos(a) * .075]); s.cap(c, c + [np.sin(a) * .035, .075, np.cos(a) * .035], .02, .013, "9aa03a" if i < 3 else "7d8f35", PAINT)
    s.cap((.1, 1.1, .12), (.2, .55, .26), .018, .02, "6a7434", BARK); s.ell((.2, .545, .26), (.045, .07, .045), "5c1f33", PAINT); return merge(ms + [s.mesh(2500)]), cards(q)
def coffee(seed):
    r = g(seed); q = []; ms = [tube([(0, -.1, 0), (.02, .5, .01), (0, 1.1, 0)], [.04, .03, .012], 6, .05, 1)]
    for y, R, n in ((.35, .5, 30), (.65, .5, 32), (.95, .36, 22), (1.2, .2, 9)): blob(r, (0, y, 0), R, n, .5, (0, .5, 0), q)
    return merge(ms), cards(q)
def fern(): r = g(2); return None, cards([((0, -.02, 0), (np.sin(i * 2.4) * .8, r.uniform(.5, .95), np.cos(i * 2.4) * .8), .3, r.uniform(.45, .7), 0, .55, (r.uniform(.8, 1.2),) * 3, None, .9) for i in range(11)])
def frailejon():
    r = g(9); q = []; ms = [tube([(0, -.1, 0), (.02, .45, 0), (.0, .95, .02)], [.17, .19, .17], 12, .12, 3, (.55, .47, .36))]
    for i in range(46):                                           # hojas secas que abrigan el tallo
        a = i * 2.4; y = .12 + .8 * i / 46; q.append(((np.sin(a) * .14, y, np.cos(a) * .14), (np.sin(a) * .5, -.8, np.cos(a) * .5), .12, .34, 0, .1, (1.0, .74, .46), None, .55))
    for i in range(54):                                           # roseta plateada
        a = i * 2.4; e = 1.45 - i * .031; q.append(((0, .93, 0), (np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)), .15, r.uniform(.5, .66), r.uniform(-.2, .2), .22, (r.uniform(1.0, 1.2),) * 3, None, .95 - .006 * i))
    for i in range(5): a = i * 1.26; q.append(((0, .98, 0), (np.sin(a) * .45, 1, np.cos(a) * .45), .1, .62, 0, .1, (1.5, 1.25, .5), None, 1))
    return merge(ms), cards(q)
def paja():
    r = g(12); return None, cards([((r.uniform(-.1, .1), -.03, r.uniform(-.1, .1)), (np.sin(i * 2.4) * .5, r.uniform(.8, 1.2), np.cos(i * 2.4) * .5), .035, r.uniform(.4, .62), 0, .3, (1.5, 1.22, .62), None, .85) for i in range(34)])
VEG = {"frailejon": frailejon, "paja": paja, "tree1": lambda: tree(1), "tree2": lambda: tree(7, 4.6), "tree3": lambda: tree(12, 3.6), "treefar": lambda: tree(5, 4.4, True), "palm": palm, "banana": bananat, "coffee1": lambda: coffee(1), "coffee2": lambda: coffee(4), "fern": fern}
if __name__ == "__main__":
    for n in sys.argv[1:]:
        if n in VEG:
            a, b = VEG[n]()
            if a: save("veg_" + n, a)
            save_cards("veg_" + n + "_leaf", b)
        else: save("prop_" + n, globals()[n]())
