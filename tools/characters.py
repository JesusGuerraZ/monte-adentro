"""Personajes y armas. +Z al frente; la mano derecha queda en -X. Pose de reposo: brazos abiertos 40°."""
import sys, numpy as np
from sculpt import *
A = np.radians(40); BONES = ["pelvis", "chest", "head", "ual", "fal", "uar", "far", "thl", "shl", "ftl", "thr", "shr", "ftr"]
def J(sd): # articulaciones
    S = np.array([sd * .195, 1.50, 0]); u = np.array([sd * np.sin(A), -np.cos(A), 0]); return S, S + u * .29, S + u * .56, u
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def weights(m):
    v = m["v"]; W = np.zeros((len(v), len(BONES)))
    body = 1.0 - ss(.96, 1.12, v[:, 1]); head = ss(1.53, 1.60, v[:, 1])
    for i, t in enumerate(m["tag"]):
        p = v[i]
        if t[:3] == "arm":
            sd = 1 if t[3] == "l" else -1; S, E, H, u = J(sd); a = (p - S) @ u; b = (p - E) @ u
            wu = ss(-.07, .06, a); wf = ss(-.045, .045, b); k = 3 if sd > 0 else 5
            W[i, 1] = 1 - wu; W[i, k] = wu * (1 - wf); W[i, k + 1] = wu * wf
        elif t[:3] == "leg":
            k = 7 if t[3] == "l" else 10; y = p[1]
            wt = 1 - ss(.84, 1.0, y); wsn = 1 - ss(.43, .55, y); wf = 1 - ss(.05, .13, y)
            W[i, 0] = 1 - wt; W[i, k] = wt * (1 - wsn); W[i, k + 1] = wt * wsn * (1 - wf); W[i, k + 2] = wt * wsn * wf
        elif t == "head": W[i, 2] = head[i] if p[1] < 1.6 else 1; W[i, 1] = 1 - W[i, 2]
        elif t == "chest": W[i, 1] = 1
        elif t == "pelvis": W[i, 0] = 1
        else: W[i, 0] = body[i]; W[i, 1] = 1 - body[i]
    b = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, b, 1); return b, w / w.sum(1, keepdims=True)

VEST = 16   # tela que toma el color elegido en el juego
P = {  # material, chaleco, mochila, bota
 "asalto": (CAMO, "808080", "474c33", "2a251f"), "explosivos": (CAMO, "808080", "454a31", "2a251f"), "enfermera": (CAMO, "808080", "4a4f36", "2a251f"), "tirador": (CAMO, "808080", "4a4a30", "2a251f"),
 "combatiente": (CLOTH, "3c3326", "4e4029", "20261c"), "explorador": (CLOTH, "423927", "54452c", "20261c"), "ametralladorista": (CLOTH, "352e24", "4a3e2a", "20261c"), "comandante": (CLOTH, "30291f", "3f3526", "191613"),
 "patrullero": (CLOTH, "23262a", "2b2d2a", "15130f"), "sicario": (CLOTH, "1c1c1e", "2a2522", "14110f"), "capataz": (CLOTH, "3a2a1c", "2e2a22", "20140c")}
def scarf(c): return {"patrullero": "d6d1c2", "sicario": "1b1b1d", "capataz": "7a1616"}.get(c, "c05a22")

def hat(k):
    s = Sculpt((-.29, 1.46, -.29), (.29, 1.98, .27), .0025); s.tag = "head"; cam = CAMO if not k.endswith("2") else VEST; g = "808080"
    if k == "casco":
        def helm(x, y, z):
            f = lambda r: (np.sqrt((x / (.112 + r)) ** 2 + ((y - 1.735) / (.118 + r)) ** 2 + ((z + .008) / (.134 + r)) ** 2) - 1) * (.112 + r)
            cut = 1.728 - y + np.where(z > .06, .022, 0) - .16 * np.clip(np.abs(x) - .06, 0, 1) * (z < .06); return np.maximum(np.maximum(f(0), -f(-.011)), cut)
        s.add(helm, (-.13, 1.68, -.16), (.13, 1.87, .15), g, CAMO, fold=.0012, ff=(60, 60, 60)); s.ring((0, 1.757, -.008), .113, .0035, g, VEST, sz=1.19, hy=.009)
        for x in (-1, 1):
            s.cap((x * .097, 1.735, .01), (x * .079, 1.632, .03), .004, .004, "2a2b22", CLOTH, sq=(.6, 1.6)); s.box((x * .113, 1.745, -.01), (.006, .012, .035), .004, "23241f", RUBBER); s.cap((x * .079, 1.632, .03), (0, 1.592, .066), .004, .004, "2a2b22", CLOTH)
            s.ell((x * .099, 1.70, -.012), (.017, .032, .026), "2b2d25", RUBBER)
        s.box((0, 1.80, .108), (.018, .016, .01), .004, "23241f", METAL, R=rot(-.5)); s.cap((-.1, 1.685, .0), (-.058, 1.645, .092), .003, .003, "1c1c1a", RUBBER); s.ell((-.054, 1.645, .096), (.009, .007, .006), "1c1c1a", RUBBER)
        s.box((0, 1.795, .126), (.062, .023, .015), .011, "20211c", RUBBER, bend=7, R=rot(-.25)); s.box((0, 1.797, .139), (.052, .017, .005), .004, "8a5a1c", GLASS, bend=7, R=rot(-.25))
    elif k.startswith("gorra"):
        s.ell((0, 1.783, -.014), (.096, .062, .11), g, cam, fold=.003, ff=(35, 25, 35), k=.004); s.cyl((0, 1.762, -.012), (0, 1.80, -.012), .098, g, cam, rd=.006, k=.01); s.box((0, 1.764, .12), (.06, .0045, .045), .004, g, cam, R=rot(.22))
        s.ell((0, 1.735, -.012), (.0885, .06, .104), op="sub", k=.002)
    elif k.startswith("pava"):
        s.ell((0, 1.785, -.012), (.1, .068, .113), g, cam, fold=.003, ff=(40, 25, 40), k=.004)
        def brim(x, y, z): r = np.sqrt(x * x + (z + .01) ** 2); return np.abs(y - 1.773 + .25 * np.maximum(r - .09, 0) + .008 * np.sin(3 * np.arctan2(x, z))) - .0045 + np.maximum(0, r - .168) * 1.2
        s.add(brim, (-.19, 1.72, -.2), (.19, 1.80, .18), g, cam); s.ring((0, 1.79, -.012), .102, .003, "2d2a1f", CLOTH, sz=1.1, hy=.01); s.ell((0, 1.735, -.012), (.0885, .062, .104), op="sub", k=.002)
    elif k == "boina2":
        s.ell((.014, 1.803, -.01), (.114, .036, .12), g, VEST, R=rot(.05, 0, -.25), k=.01, fold=.004, ff=(30, 30, 30)); s.ring((0, 1.772, -.008), .093, .005, "1c1a16", CLOTH, sz=1.16, hy=.012); s.ell((.035, 1.79, .106), (.011, .011, .004), "c79a35", METAL)
    elif k.startswith("sombrero"):
        c = "d8c79a" if k == "sombrero" else "3b2a1c"; s.ell((0, 1.80, -.012), (.096, .082, .109), c, STRAW, k=.004); s.ell((0, 1.885, -.012), (.03, .02, .06), op="sub", k=.02)
        s.add(lambda x, y, z: np.abs(y - 1.782 - 1.3 * np.maximum(np.sqrt(x * x + (z + .012) ** 2) - .1, 0) ** 1.6 * (np.abs(x) * 6 + .1)) - .0045 + np.maximum(0, np.sqrt(x * x + (z + .012) ** 2) - .195), (-.21, 1.76, -.22), (.21, 1.85, .2), c, STRAW)
        s.ring((0, 1.80, -.012), .098, .004, "1b1410", CLOTH, sz=1.12, hy=.014); s.ell((0, 1.735, -.012), (.0885, .062, .104), op="sub", k=.002)
    elif k == "trapo":                                                                            # pañoleta sobre la boca
        s.ell((0, 1.655, .022), (.078, .043, .088), g, VEST, k=.004, fold=.004, ff=(28, 45, 28)); s.ell((0, 1.60, .035), (.05, .05, .05), g, VEST, k=.02, fold=.004, ff=(28, 45, 28))
    elif k in ("gafas1", "gafas2"):
        for x in (-1, 1):
            if k == "gafas1": s.box((x * .034, 1.713, .096), (.031, .018, .003), .003, "15171a", GLASS, R=rot(0, x * .42)); s.cap((x * .062, 1.722, .083), (x * .084, 1.715, -.01), .003, .003, "17181a", RUBBER)
            else:
                s.box((x * .031, 1.711, .1055), (.022, .016, .0018), .001, "1a1a1a", METAL, R=rot(0, x * .15)); s.box((x * .031, 1.711, .1055), (.0195, .0135, .004), .001, op="sub", R=rot(0, x * .15)); s.cap((x * .052, 1.716, .102), (x * .083, 1.715, -.005), .0018, .0018, "1a1a1a", METAL)
        s.cap((-.012, 1.716, .108), (.012, 1.716, .108), .002, .002, "1a1a1a", METAL)
    return s.mesh(3500)

def gear(cls):
    """Equipo que va sobre la ropa: chaleco, mochila, correas, rodilleras y botas."""
    ctype, vest, pack, boot = P[cls]; gue = ctype == CLOTH; VM = CLOTH if gue else VEST
    s = Sculpt((-.68, -.01, -.46), (.68, 1.62, .32), .0056)
    for sd, n in ((1, "l"), (-1, "r")):
        S, E, H, u = J(sd); s.tag = "arm" + n; out = np.array([sd * np.cos(A), np.sin(A), 0])
        if gue and sd > 0: s.cyl(S + u * .15, S + u * .20, .074, scarf(cls), CLOTH, rd=.01, r2=.070, fold=.002, ff=(30, 50, 30))
        if not gue and sd > 0:
            for i, cc in enumerate(("e2b21f", "e2b21f", "1d3b86", "ab231c")): s.box(S + out * .058 + u * (.125 + i * .0125), (.0045, .0066, .024), .001, cc, CLOTH, R=np.stack([out, u, [0, 0, 1]], 1))
        if cls == "enfermera" and sd < 0:
            s.cyl(S + u * .145, S + u * .21, .073, "dcd7c9", CLOTH, rd=.008, r2=.068); q = S + u * .178 + out * .066; R = np.stack([out, u, [0, 0, 1]], 1); s.box(q, (.007, .021, .007), .001, "a32018", CLOTH, R=R); s.box(q, (.007, .007, .021), .001, "a32018", CLOTH, R=R)
        if not gue: s.ell(E - np.array([0, 0, .030]), (.036, .046, .026), "2e3027", RUBBER, k=.006)
        s.tag = "leg" + n; x = sd * .1; s.ell((x + sd * .078, .70, 0), (.022, .078, .06), "808080" if not gue else "5c5033", CAMO if not gue else CLOTH, fold=.004, ff=(30, 30, 30))
        if gue: s.cap((x, .33, -.004), (x, .1, -.008), .074, .05, boot, RUBBER, k=.006); s.ring((x, .335, -.004), .07, .005, "39402f", RUBBER, hy=.01)
        else:
            s.cap((x, .235, -.006), (x, .08, -.01), .058, .049, boot, RUBBER, k=.01); s.ring((x, .245, -.006), .058, .005, "1f1b16", RUBBER, hy=.008)
            for i in range(5): s.cap((x - .024, .1 + i * .027, .046 + (.02 if i == 0 else 0)), (x + .024, .1 + i * .027, .046 + (.02 if i == 0 else 0)), .0042, .0042, "0f0e0c", CLOTH)
            s.ell((x, .495, .066), (.05, .068, .026), "2e3027", RUBBER, k=.004); s.ring((x, .47, .0), .073, .004, "2a2b22", CLOTH, hy=.009)
        s.ell((x, .055, .035), (.046, .048, .1), boot, RUBBER, k=.03); s.ell((x, .05, .085), (.045, .038, .052), boot, RUBBER, k=.02); s.box((x, .016, .033), (.047, .017, .125), .014, "0d0c0b", RUBBER, k=.003); s.box((x, .02, -.055), (.038, .022, .03), .008, "0d0c0b", RUBBER)
    s.tag = "torso"; s.ring((0, 1.03, -.003), .163, .009, "26241c", CLOTH, sz=.84, hy=.022); s.box((0, 1.03, .143), (.026, .02, .006), .004, "33332c", METAL); s.tag = "chest"
    if cls == "explorador":
        for x in (-1, 1): s.cap((x * .1, 1.5, .08), (x * .105, 1.24, .14), .013, .013, vest, VM, sq=(1.6, .5)); s.cap((x * .1, 1.525, .05), (x * .1, 1.5, -.1), .013, .013, vest, VM, sq=(1.6, .6))
        for i in range(-2, 3): s.box((i * .062, 1.19, .152 - .006 * i * i), (.027, .048, .02), .009, vest, VM, R=rot(0, i * .22), fold=.0015, ff=(40, 40, 40)); s.box((i * .062, 1.225, .157 - .006 * i * i), (.029, .016, .021), .006, "4d4330", CLOTH, R=rot(0, i * .22))
    else:
        for z in (1, -1): s.box((0, 1.33, z * .138), (.142, .152, .021), .016, vest, VM, bend=z * 1.6, fold=.0015, ff=(30, 30, 30))
        s.ring((0, 1.23, 0), .184, .011, vest, VM, sz=.80, hy=.055)
        for x in (-1, 1): s.cap((x * .098, 1.46, .13), (x * .098, 1.565, .03), .017, .02, vest, VM, sq=(1.7, .7), k=.01); s.cap((x * .098, 1.565, .03), (x * .098, 1.47, -.13), .02, .017, vest, VM, sq=(1.7, .7), k=.01)
        dk = "5a5a5a" if not gue else "2a241b"
        for i in range(4): s.box((0, 1.395 + i * .024, .161), (.105, .0055, .003), .002, dk, VM, bend=1.6)
        for i in (-1, 0, 1):
            s.box((i * .083, 1.235, .176 - .012 * abs(i)), (.036, .068, .021), .01, vest, VM, R=rot(0, i * .15), fold=.0012, ff=(40, 40, 40)); s.box((i * .083, 1.283, .182 - .012 * abs(i)), (.038, .024, .021), .007, "909090" if not gue else vest, VM, R=rot(0, i * .15)); s.box((i * .083, 1.262, .204 - .012 * abs(i)), (.007, .012, .003), .002, "22221d", RUBBER, R=rot(0, i * .15))
        for x in (-1, 1): s.box((x * .188, 1.2, .01), (.022, .06, .042), .012, vest, VM, fold=.0012, ff=(40, 40, 40))
        s.box((-.095, 1.415, .168), (.02, .034, .013), .005, "1d1e1a", RUBBER, bend=1); s.cap((-.095, 1.44, .168), (-.095, 1.49, .16), .004, .003, "1d1e1a", RUBBER)
        if gue:
            for i in range(26 if cls == "ametralladorista" else 0): t = i / 25; q = np.array([.13 - .27 * t, 1.5 - .36 * t, .138 + .05 * np.sin(t * 3.14)]); s.cap(q, q + [.013, .026, .002], .0062, .004, "a87a2c", METAL)
        else: s.ell((.1, 1.36, .172), (.02, .026, .02), "3a4228", PAINT); s.cyl((.1, 1.38, .172), (.1, 1.4, .172), .009, "8a8a7c", METAL)
    if gue: s.ell((0, 1.545, .004), (.088, .03, .086), scarf(cls), CLOTH, k=.006, fold=.005, ff=(30, 55, 30)); s.ell((0, 1.56, .0), (.066, .05, .064), op="sub", k=.004); s.box((0, 1.515, .092), (.045, .035, .012), .01, scarf(cls), CLOTH, R=rot(-.35, 0, .78), k=.01, fold=.003, ff=(30, 30, 30))
    big = {"asalto": 1., "explosivos": 1.12, "enfermera": 1.08, "tirador": .85, "explorador": .7, "combatiente": .95, "ametralladorista": 1.05, "comandante": .8, "patrullero": .75, "sicario": .55, "capataz": .6}[cls]; by = 1.3; bz = -.178 - .085 * big
    s.box((0, by, bz), (.145 * big, .19 * big, .08 * big), .055, pack, CLOTH if gue else CAMO, fold=.006, ff=(16, 24, 16)); s.box((0, by + .165 * big, bz - .004), (.15 * big, .045, .088 * big), .035, pack, CLOTH if gue else VEST, fold=.004, ff=(18, 24, 18), k=.01)
    s.box((0, by - .06, bz - .088 * big), (.1 * big, .085 * big, .032), .022, pack, CLOTH if gue else VEST, fold=.004, ff=(24, 24, 24), k=.006)
    for x in (-1, 1): s.box((x * .06 * big, by + .02, bz - .083 * big), (.0085, .15 * big, .006), .003, "2a291f", CLOTH); s.box((x * .06 * big, by + .09, bz - .1 * big), (.013, .014, .006), .003, "1b1b18", RUBBER)
    s.cap((-.17 * big, by + .235 * big, bz - .01), (.17 * big, by + .235 * big, bz - .01), .043, .043, "6f6a4a" if not gue else "57482e", CLOTH, fold=.004, ff=(14, 40, 40))
    if cls in ("asalto", "comandante"): s.box((.135 * big, by + .02, bz), (.026, .1, .036), .008, "2a2d22", METAL); s.cap((.135 * big, by + .1, bz), (.16 * big, 1.60, bz - .015), .0052, .0045, "141412", RUBBER)
    if cls == "enfermera": s.box((0, by - .06, bz - .124 * big), (.062, .062, .004), .003, "dcd7c9", CLOTH); s.box((0, by - .06, bz - .127 * big), (.045, .014, .005), .002, "a32018", CLOTH); s.box((0, by - .06, bz - .127 * big), (.014, .045, .005), .002, "a32018", CLOTH)
    if cls == "explosivos": s.cyl((-.165, 1.12, bz), (-.165, 1.5, bz), .019, "55583f", METAL); s.cap((-.165, 1.5, bz), (-.165, 1.57, bz + .02), .008, .008, "1d1e1a", RUBBER); s.cyl((-.165, 1.1, bz), (-.165, 1.125, bz), .055, "2b2d24", METAL)
    s.tag = "pelvis"; s.box((-.19, .98, .0), (.024, .06, .045), .014, vest, VM, fold=.0015, ff=(40, 40, 40)); s.box((.185, .985, -.04), (.026, .05, .05), .018, vest, VM, fold=.0015, ff=(40, 40, 40)); s.ell((.12, .985, -.145), (.05, .062, .035), "4a4f35", CLOTH, k=.01)
    if not gue: s.box((-.195, .84, .02), (.018, .06, .034), .01, "1f201b", RUBBER); s.cap((-.2, .9, .0), (-.2, .885, .045), .012, .011, "141412", METAL)
    return s.mesh(17000)

def gun(kind):
    s = Sculpt((-.09, -.2, -.36), (.12, .2, 1.06), .0027 if kind != "sniper" else .0029); k = "191a18"; g2 = "24251f"; wood = "6a3d20"; M = METAL
    s.box((0, .055, .05), (.0185, .036, .125), .006, k, M); s.box((0, .087, .05), (.015, .012, .12), .008, g2, M); s.box((.019, .06, .06), (.002, .009, .032), .001, "3a3b38", M); s.cap((-.03, .064, .1), (-.018, .064, .1), .005, .005, g2, M)
    s.ring((0, .0, .012), .0001, .0001) if False else s.box((0, .003, .035), (.004, .003, .032), .002, k, M); s.cap((0, .012, .035), (0, -.012, .03), .003, .003, k, M); s.box((0, -.008, .066), (.004, .014, .003), .002, k, M)
    gc, gm = (wood, WOOD) if kind == "ak" else (("4b5135", PAINT) if kind == "sniper" else ("20211d", RUBBER))
    s.box((0, -.04, -.03), (.0145, .055, .021), .011, gc if kind != "ak" else "1b1a17", gm if kind != "ak" else RUBBER, R=rot(.32), k=.006)
    if kind in ("ak", "sniper"):
        s.box((0, .03, -.19), (.0175, .042, .12), .014, gc, gm, R=rot(-.1), k=.01); s.box((0, .018, -.312), (.018, .056, .008), .005, "171614", RUBBER, R=rot(-.06))
        if kind == "sniper": s.box((0, .085, -.19), (.015, .014, .07), .01, gc, gm, k=.01)
    else:
        s.cap((0, .07, -.07), (0, .065, -.3), .008, .008, k, M); s.cap((0, .035, -.075), (0, -.03, -.3), .008, .008, k, M); s.box((0, .018, -.305), (.013, .062, .008), .006, "171614", RUBBER); s.box((0, .073, -.2), (.013, .012, .06), .009, g2, RUBBER)
    y = .062; Z = {"rifle": .6, "ak": .58, "mg": .76, "sniper": .95}[kind]
    if kind in ("rifle", "ak"):
        for i in range(9): t = i / 8; s.box((0, -.02 - .17 * t, .115 + .055 * t ** 1.7), (.0115, .015, .03), .006, "1f201d", M, R=rot(-.12 - .42 * t), k=.004)
        s.box((0, .05, .265), (.022, .025, .085), .012, gc if kind == "ak" else "20211d", gm, k=.003); s.box((0, .092, .26), (.0155, .012, .075), .009, gc if kind == "ak" else "20211d", gm)
        for i in range(5): s.cyl((-.03, .055, .205 + i * .028), (.03, .055, .205 + i * .028), .005, op="sub")
        s.cyl((0, y, .3), (0, y, Z), .0085, k, M); s.cyl((0, .092, .33), (0, .092, .43), .007, k, M); s.box((0, .078, .43), (.009, .02, .012), .004, k, M); s.cyl((0, y, Z - .05), (0, y, Z), .0125, k, M); s.box((0, .095, .5), (.004, .026, .006), .002, k, M); s.ring((0, .118, .5), .009, .0022, k, M)
        if kind == "rifle": s.box((0, .102, .05), (.011, .005, .1), .002, k, M); s.box((0, .128, .06), (.019, .024, .038), .009, k, M); s.cyl((0, .13, .09), (0, .13, .1), .0155, "7a2c1c", GLASS); s.cyl((0, .13, .018), (0, .13, .024), .0155, "39505a", GLASS)
        else: s.box((0, .098, .155), (.012, .008, .025), .003, k, M)
    if kind == "mg":
        s.box((0, .096, .05), (.024, .012, .12), .005, k, M); s.box((.045, -.035, .1), (.045, .058, .05), .01, "4a4f35", CLOTH, fold=.0015, ff=(40, 40, 40)); s.box((0, .046, .27), (.021, .021, .09), .008, "20211d", RUBBER)
        for i in range(7): s.cap((.022 + i * .0085, .062 - i * i * .0016, .075), (.022 + i * .0085, .062 - i * i * .0016, .13), .0046, .003, "a87a2c", M)
        s.cyl((0, y, .2), (0, y, .62), .0155, k, M)
        for i in range(12): s.ring((0, 0, 0), .001, .001) if False else s.cyl((0, y, .39 + i * .018), (0, y, .397 + i * .018), .0195, k, M, rd=.002)
        s.cyl((0, y, .6), (0, y, Z), .0095, k, M); s.cyl((0, y, Z - .06), (0, y, Z), .0145, k, M); s.cyl((0, .033, .33), (0, .033, .56), .008, k, M); s.box((0, .125, .02), (.005, .014, .035), .003, k, M); s.cap((0, .11, .28), (0, .15, .34), .006, .006, k, M); s.cap((0, .15, .34), (0, .15, .42), .009, .009, "20211d", RUBBER)
        for x in (-1, 1): s.cap((x * .01, .04, .57), (x * .055, -.13, .52), .006, .005, k, M); s.ell((x * .056, -.135, .52), (.011, .006, .014), k, RUBBER)
    if kind == "sniper":
        s.box((0, .04, .28), (.022, .024, .17), .014, gc, gm, k=.01); s.box((0, -.005, .09), (.014, .035, .035), .006, k, M); s.cyl((0, y, .15), (0, y, Z), .0125, k, M, r2=.0095); s.cyl((0, y, Z - .08), (0, y, Z), .016, k, M)
        for i in range(3): s.box((0, y, Z - .062 + i * .02), (.02, .006, .005), .002, op="sub")
        s.cyl((0, .128, -.03), (0, .128, .2), .0135, k, M); s.cyl((0, .128, .17), (0, .128, .27), .017, k, M, r2=.0255); s.cyl((0, .128, .265), (0, .128, .272), .022, "3a5a68", GLASS); s.cyl((0, .128, -.09), (0, .128, -.02), .021, k, M); s.cyl((0, .128, -.094), (0, .128, -.088), .017, "3a5a68", GLASS); s.cyl((0, .128, .07), (0, .158, .07), .011, k, M); s.cyl((0, .128, .07), (.03, .128, .07), .011, k, M)
        for z in (.015, .13): s.box((0, .108, z), (.0145, .018, .009), .003, k, M)
        s.cap((.018, .075, -.02), (.05, .055, -.03), .005, .005, "2c2d29", M); s.ell((.052, .054, -.031), (.009, .009, .009), k, M)
        for x in (-1, 1): s.cap((x * .012, .02, .42), (x * .022, .012, .25), .006, .005, k, M)
    return s.mesh(7000)

if __name__ == "__main__":
    for n in sys.argv[1:]:
        if n.startswith("gun_"): save(n, gun(n[4:]))
        else: m = hat(n[4:]) if n.startswith("hat_") else gear(n); b, w = weights(m); save(n if n.startswith("hat_") else "eq_" + n, m, b, w)
