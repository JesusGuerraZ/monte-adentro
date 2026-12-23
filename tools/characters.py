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

SK = {"a": "a87450", "b": "5b3827", "c": "6f4730", "d": "9a6846", "e": "b08058", "f": "7d5238", "g": "8c5c3e"}
P = {  # piel, tela, material, chaleco, mochila, bota
 "asalto": ("d", CAMO, "4d5238", "474c33", "1b1916"), "explosivos": ("b", CAMO, "4d5238", "454a31", "1b1916"),
 "enfermera": ("c", CAMO, "50553b", "4a4f36", "1b1916"), "tirador": ("a", CAMO, "4a4f35", "4a4a30", "1b1916"),
 "combatiente": ("g", CLOTH, "3c3326", "4e4029", "20261c"), "explorador": ("f", CLOTH, "423927", "54452c", "20261c"),
 "ametralladorista": ("d", CLOTH, "352e24", "4a3e2a", "20261c"), "comandante": ("a", CLOTH, "30291f", "3f3526", "191613"),
 "patrullero": ("e", CLOTH, "23262a", "2b2d2a", "15130f"), "sicario": ("d", CLOTH, "1c1c1e", "2a2522", "14110f"), "capataz": ("a", CLOTH, "3a2a1c", "2e2a22", "20140c"), "contador": ("e", CLOTH, "", "", "15110e"),
 "asalto2": ("b", CAMO, "4d5238", "474c33", "1b1916"), "tirador2": ("c", CAMO, "4a4f35", "4a4a30", "1b1916"),
 "civil0": ("g", CLOTH, "", "", "2a1d15"), "civil1": ("e", CLOTH, "", "", "33241a")}

FEM = {"asalto", "enfermera", "civil0"}
TOP = {"patrullero": ("2d3236", "2a2d26", "d6d1c2"), "sicario": ("6b2430", "26324a", "1b1b1d"), "capataz": ("4a4436", "2f2a22", "7a1616")}   # camisa, pantalón, distintivo
def cap_of(c): return TOP[c][0] if c in TOP else "6a5d3a"
def scarf(c): return TOP[c][2] if c in TOP else "c05a22"

def head(cls):
    s = Sculpt((-.29, 1.46, -.29), (.29, 1.98, .27), .0025); s.tag = "head"
    skin = SK[P[cls][0]]; fem = cls in FEM; sk = tuple(int(skin[i:i + 2], 16) / 255 for i in (0, 2, 4))
    dk = tuple(c * .72 for c in sk); lip = (sk[0] * .86, sk[1] * .70, sk[2] * .70); K = dict(mat=SKIN)
    s.cap((0, 1.47, -.022), (0, 1.62, -.008), .056 if fem else .064, .05 if fem else .058, skin, sq=(1, 1), **K)
    if not fem: s.ell((0, 1.578, .043), (.012, .016, .012), skin, k=.02, **K)
    s.ell((0, 1.727, -.01), (.077, .094, .094), skin, k=.03, **K)
    s.ell((0, 1.668, .024), (.056 if fem else .062, .06, .062), skin, k=.035, **K)
    s.ell((0, 1.622, .062), (.019 if fem else .026, .017, .019), skin, k=.03, **K)
    for x in (-1, 1):
        s.ell((x * .043, 1.682, .052), (.026, .027, .024), skin, k=.03, **K)
        s.cap((x * .012, 1.738, .087), (x * .05, 1.737, .068), .0095 if not fem else .007, .008, skin, k=.018, **K)
        s.ell((x * .031, 1.716, .092), (.0185, .0105, .011), op="sub", k=.012)
        s.ell((x * .031, 1.7155, .0735), (.0152, .0152, .0152), "e9e4da", EYE)
        def lid(px, py, pz, x=x):
            dx, dy, dz = px - x * .031, py - 1.7155, pz - .0735; q = np.sqrt(dx * dx + dy * dy + dz * dz)
            op = (.0062 if not fem else .0068) * np.sqrt(np.clip(1 - (dx / .0158) ** 2, 0, 1)) - np.abs(dy - .0004)
            return np.maximum(q - .0171, np.where(dz > 0, op, -1))
        s.add(lid, (x * .031 - .019, 1.697, .054), (x * .031 + .019, 1.734, .092), dk, SKIN, k=.0015)
        s.cap((x * .014, 1.7435, .096), (x * .052, 1.7445, .078), .0062 if not fem else .0042, .003, "17100c", HAIR, k=.002)
        s.ell((x * .079, 1.705, -.008), (.0085, .028, .017), skin, R=rot(0, x * .35, 0), k=.006, **K)
        s.ell((x * .012, 1.688, .099), (.0085, .0075, .0095), skin, k=.008, **K)
        s.ell((x * .0075, 1.6825, .103), (.0038, .003, .005), dk, SKIN, op="paint")
    s.cap((0, 1.735, .084), (0, 1.695, .108), .0075, .0095, skin, k=.014, **K)
    s.ell((0, 1.652, .066), (.034, .022, .02), skin, k=.02, **K); s.cap((-.019, 1.6545, .0795), (.019, 1.6545, .0795), .0042, .0042, lip, k=.007, **K); s.cap((-.015, 1.6475, .0795), (.015, 1.6475, .0795), .0052, .0052, lip, k=.007, **K)
    s.cap((-.022, 1.6512, .0868), (.022, 1.6512, .0868), .0012, .0012, op="sub", k=.003)
    if cls in ("ametralladorista", "comandante", "explosivos", "capataz", "contador"):                                   # barba
        s.ell((0, 1.632, .034), (.064, .036, .062), "17110d", HAIR, k=.006, fold=.0015, ff=(160, 60, 160)) if cls in ("ametralladorista", "comandante") else None
        s.cap((-.026, 1.667, .087), (.026, 1.667, .087), .0045, .0045, "17110d", HAIR, k=.004)
    hair = "120d0a"
    s.ell((0, 1.742, -.022), (.083, .092, .092), hair, HAIR, k=.004, fold=.0018, ff=(150, 40, 90)) if not cls == "x" else None
    s.box((0, 1.70, .1), (.062, .062, .05), .02, op="sub") if False else None
    # la cara vuelve a salir por delante del pelo
    for q in [((0, 1.72, .012), (.074, .062, .083))]: s.ell(q[0], q[1], skin, k=.003, **K)
    if fem:
        s.ell((0, 1.70, -.1), (.036, .036, .03), hair, HAIR, k=.015, fold=.003, ff=(130, 60, 130))
        if cls != "enfermera":
            for i in range(6): s.ell((.012 * (-1) ** i, 1.675 - i * .03, -.118 - .004 * i), (.021, .023, .018), hair, HAIR, k=.006, fold=.002, ff=(150, 80, 150))
    vest = P[cls][2] or "5a4a38"
    if cls in ("asalto", "explosivos", "enfermera"):
        def helm(x, y, z):
            f = lambda r: (np.sqrt((x / (.112 + r)) ** 2 + ((y - 1.735) / (.118 + r)) ** 2 + ((z + .008) / (.134 + r)) ** 2) - 1) * (.112 + r)
            cut = 1.728 - y + .20 * np.maximum(z, 0) * 0 + np.where(z > .06, .022, 0) - .16 * np.clip(np.abs(x) - .06, 0, 1) * (z < .06)
            return np.maximum(np.maximum(f(0), -f(-.011)), cut)
        s.add(helm, (-.13, 1.68, -.16), (.13, 1.87, .15), "808080", CAMO, fold=.0012, ff=(60, 60, 60))
        s.ring((0, 1.757, -.008), .113, .0035, vest, CLOTH, sz=1.19, hy=.009)
        for x in (-1, 1):
            s.cap((x * .099, 1.735, .01), (x * .07, 1.632, .04), .0045, .0045, "2a2b22", CLOTH, sq=(.6, 1.6)); s.box((x * .113, 1.745, -.01), (.006, .012, .035), .004, "23241f", RUBBER)
        s.cap((-.07, 1.632, .04), (0, 1.602, .062), .0045, .0045, "2a2b22", CLOTH); s.cap((.07, 1.632, .04), (0, 1.602, .062), .0045, .0045, "2a2b22", CLOTH)
        s.box((0, 1.80, .108), (.018, .016, .01), .004, "23241f", METAL, R=rot(-.5))
        if cls == "explosivos":
            s.box((0, 1.79, .125), (.066, .026, .018), .012, "20211c", RUBBER, bend=7, R=rot(-.25)); s.box((0, 1.792, .141), (.055, .019, .006), .005, "8a5a1c", GLASS, bend=7, R=rot(-.25))
        if cls == "asalto":
            for x in (-1, 1): s.ell((x * .104, 1.70, -.004), (.017, .032, .026), "2b2d25", RUBBER)
            s.cap((-.1, 1.685, .01), (-.045, 1.652, .098), .0035, .0035, "1c1c1a", RUBBER); s.ell((-.042, 1.651, .1), (.009, .007, .006), "1c1c1a", RUBBER)
        if cls == "enfermera": s.box((-.105, 1.785, .02), (.012, .015, .015), .003, "ddd8ca", CLOTH, R=rot(0, 0, .5)); s.box((-.115, 1.79, .02), (.006, .012, .004), .001, "a32018", CLOTH, R=rot(0, 0, .5)); s.box((-.115, 1.79, .02), (.006, .004, .012), .001, "a32018", CLOTH, R=rot(0, 0, .5))
    elif cls in ("tirador", "explorador"):
        c = "6a5d3a"; mt = P[cls][1]
        s.ell((0, 1.785, -.012), (.1, .068, .11), c, mt, fold=.003, ff=(40, 25, 40), k=.004)
        def brim(x, y, z):
            r = np.sqrt(x * x + (z + .01) ** 2); return np.abs(y - 1.778 + .25 * np.maximum(r - .09, 0) - .28 * np.abs(x) * (np.abs(x) > .1) * 0 + .008 * np.sin(3 * np.arctan2(x, z))) - .0045 + np.maximum(0, r - .172) * 1.2
        s.add(brim, (-.19, 1.73, -.2), (.19, 1.80, .18), c, mt)
        s.ring((0, 1.79, -.012), .102, .003, "2d2a1f", CLOTH, sz=1.1, hy=.01)
        if cls == "tirador":
            r = np.random.default_rng(3)
            for i in range(46):
                a = r.uniform(0, 6.28); q = np.array([np.sin(a) * .13, 1.785, np.cos(a) * .135 - .01]); s.cap(q, q + [np.sin(a) * .05, -r.uniform(.01, .07) if np.cos(a) < .3 else r.uniform(-.005, .02), np.cos(a) * .05], .005, .002, ["5a6236", "6d6a3c", "434d2a"][i % 3], CLOTH)
    elif cls == "comandante":
        s.ell((.012, 1.80, -.01), (.112, .035, .115), "2a3020", CLOTH, R=rot(.05, 0, -.25), k=.01, fold=.004, ff=(30, 30, 30)); s.ring((0, 1.772, -.008), .092, .005, "1c2016", CLOTH, sz=1.16, hy=.012); s.ell((.035, 1.79, .1), (.011, .011, .004), "c79a35", METAL)
    elif cls in ("combatiente", "ametralladorista", "patrullero", "sicario"):
        c = cap_of(cls) if cls != "sicario" else "1b1b1d"; s.ell((0, 1.785, -.014), (.094, .058, .106), c, CLOTH, fold=.003, ff=(35, 25, 35), k=.004); s.cyl((0, 1.768, -.012), (0, 1.80, -.012), .096, c, CLOTH, rd=.006, k=.01)
        s.box((0, 1.768, .12), (.06, .0045, .045), .004, c, CLOTH, R=rot(.22), bend=0)
        if cls == "ametralladorista": s.ell((0, 1.655, .03), (.069, .043, .072), "b9551f", CLOTH, k=.004, fold=.004, ff=(28, 45, 28)); s.ell((0, 1.61, .05), (.045, .05, .045), "b9551f", CLOTH, k=.02, fold=.004, ff=(28, 45, 28))
    elif cls != "contador":                                                                       # sombrero vueltiao / aguadeño
        c = "d8c79a" if cls != "capataz" else "3b2a1c"; s.ell((0, 1.80, -.012), (.092, .082, .104), c, STRAW, k=.004); s.ell((0, 1.885, -.012), (.03, .02, .06), op="sub", k=.02)
        s.add(lambda x, y, z: np.abs(y - 1.782 - 1.3 * np.maximum(np.sqrt(x * x + (z + .012) ** 2) - .1, 0) ** 1.6 * (np.abs(x) * 6 + .1)) - .0045 + np.maximum(0, np.sqrt(x * x + (z + .012) ** 2) - .195), (-.21, 1.76, -.22), (.21, 1.85, .2), c, STRAW)
        s.ring((0, 1.80, -.012), .094, .004, "1b1410", CLOTH, sz=1.12, hy=.014)
        if cls == "civil1":
            for x in (-1, 1): s.ring((x * .031, 0, 0), .001, .001) if False else s.box((x * .032, 1.714, .099), (.021, .0145, .0018), .001, "1a1a1a", METAL); s.box((x * .032, 1.714, .1), (.0185, .012, .0022), .001, "a9c0c4", GLASS); s.cap((x * .053, 1.717, .097), (x * .08, 1.715, .0), .0018, .0018, "1a1a1a", METAL)
            s.cap((-.012, 1.716, .101), (.012, 1.716, .101), .0018, .0018, "1a1a1a", METAL); s.cap((-.026, 1.667, .088), (.026, 1.667, .088), .005, .004, "5b5650", HAIR, k=.004)
    if cls == "contador":
        for x in (-1, 1): s.box((x * .032, 1.714, .099), (.021, .0145, .0018), .001, "1a1a1a", METAL); s.box((x * .032, 1.714, .1), (.0185, .012, .0022), .001, "a9c0c4", GLASS); s.cap((x * .053, 1.717, .097), (x * .08, 1.715, .0), .0018, .0018, "1a1a1a", METAL)
    if P[cls][1] == CLOTH and P[cls][2]:                                                          # pañoleta naranja
        s.ell((0, 1.555, 0), (.082, .03, .078), scarf(cls), CLOTH, k=.006, fold=.005, ff=(30, 55, 30)); s.box((0, 1.52, .073), (.045, .035, .012), .01, scarf(cls), CLOTH, R=rot(-.35, 0, .78), k=.01, fold=.003, ff=(30, 30, 30))
    return s.mesh(13000)

def body(cls):
    skin, ctype, vest, pack, boot = P[cls]; skin = SK[skin]; civ = cls.startswith("civil") or cls == "contador"; gue = ctype == CLOTH and not civ; fem = cls in FEM
    s = Sculpt((-.68, -.01, -.46), (.68, 1.62, .32), .0062)
    top = {"civil0": "d9cdb4", "civil1": "7e96a3", "contador": "d8d6cf"}.get(cls, cap_of(cls)); pan = {"civil0": "39465f", "civil1": "51432f", "contador": "2b2d33"}.get(cls, TOP[cls][1] if cls in TOP else "5c5033"); C = dict(mat=ctype)
    w = .93 if fem else 1.0
    F = dict(fold=.0045, ff=(22, 34, 22))
    s.tag = "torso"
    s.ell((0, 1.36, -.005), (.178 * w, .2, .122), top, k=.04, **C, **F); s.ell((0, 1.14, 0), (.15 * w, .17, .112), top, k=.07, **C, **F); s.ell((0, .97, -.005), (.168, .12, .122), pan, k=.05, **C, **F)
    s.cap((-.15 * w, 1.485, -.005), (.15 * w, 1.485, -.005), .058, .058, top, k=.05, **C, **F); s.ring((0, 1.54, -.008), .064, .009, top, ctype, hy=.018, k=.01)
    if fem and civ: s.ell((0, 1.34, .07), (.13, .07, .07), top, k=.05, **C, **F)
    for sd, n in ((1, "l"), (-1, "r")):
        S, E, H, u = J(sd); S2 = np.array([sd * .182 * w, 1.485, 0]); s.tag = "arm" + n; sc = .92 if fem else 1
        s.cap(S2, E, .068 * sc, .053 * sc, top, k=.045, **C, fold=.006, ff=(26, 26, 26)); f0 = E + u * .20
        short = cls == "civil1"
        s.cap(E, f0, .053 * sc, .04 * sc, skin if short else top, SKIN if short else ctype, k=.02, **({} if short else dict(fold=.0055, ff=(34, 34, 34))))
        if not short: s.cyl(E + u * .185, E + u * .212, .043, top, ctype, rd=.006, k=.008)
        glove = not civ and not gue; hc = "34352a" if glove else skin; hm = CLOTH if glove else SKIN
        s.cap(E + u * .19, E + u * .24, .027, .03, hc, hm, k=.012); pc = E + u * .27; r3 = np.array([[np.cos(A) * sd, u[0], 0], [np.sin(A), u[1], 0], [0, 0, 1]])
        s.box(pc, (.018, .042, .042), .016, hc, hm, R=np.stack([[sd * np.cos(A), np.sin(A), 0], u, [0, 0, 1]], 1), k=.015)
        side = np.array([-sd * np.cos(A), -np.sin(A), 0])
        for i in range(4):                                                                       # dedos cerrados sobre la empuñadura
            b0 = pc + u * .036 + np.array([0, 0, .031 - i * .021]); b1 = b0 + u * .028 + side * .012; b2 = b1 + side * .034 - u * .004; b3 = b2 - u * .026
            for a_, b_ in ((b0, b1), (b1, b2), (b2, b3)): s.cap(a_, b_, .0098, .0092, hc, hm, k=.004)
        s.cap(pc + np.array([0, 0, .03]) - u * .02, pc + np.array([0, 0, .055]) + side * .03 + u * .012, .0125, .0105, hc, hm, k=.008)
        if gue and sd > 0: s.cap(S + u * .11, S + u * .165, .073, .07, scarf(cls), CLOTH, fold=.003, ff=(30, 50, 30))
        if not gue and not civ and sd > 0:
            for i, cc in enumerate(("e2b21f", "e2b21f", "1d3b86", "ab231c")): q = S + u * (.095 + i * .013); s.add(lambda x, y, z, q=q: np.maximum(np.abs((x - q[0]) * u[0] + (y - q[1]) * u[1]) - .0068, np.maximum(np.abs(z) - .026, (x - q[0]) * -np.cos(A) - (y - q[1]) * np.sin(A) - 0)), q - .12, q + .12, cc, CLOTH, op="paint")
        if cls == "enfermera" and sd < 0:
            s.cap(S + u * .11, S + u * .17, .069, .066, "dcd7c9", CLOTH); q = S + u * .14 + np.array([-np.cos(A), np.sin(A), 0]) * .06
            s.ell(q, (.03, .009, .009), "a32018", CLOTH, op="paint", R=rot(0, 0, 0)); s.ell(q + [0, 0, 0], (.03, .009, .026), "a32018", CLOTH, op="paint"); s.ell(q, (.03, .028, .008), "a32018", CLOTH, op="paint")
        if not civ and not gue: s.ell(E - np.array([0, 0, .032]), (.04, .048, .026), "2e3027", RUBBER, k=.006)
        s.tag = "leg" + n; x = sd * .1
        s.cap((x * .92, .92, 0), (x, .49, .008), .096, .068, pan, k=.035, **C, fold=.007, ff=(22, 20, 22)); s.cap((x, .49, .008), (x, .2, -.004), .066, .056, pan, k=.03, **C, fold=.007, ff=(26, 36, 26))
        if not civ: s.ell((x + sd * .085, .70, 0), (.022, .078, .06), pan, k=.012, **C, fold=.004, ff=(30, 30, 30)); s.box((x + sd * .1, .752, 0), (.012, .014, .058), .006, pan, k=.004, **C)
        if gue: s.cap((x, .33, -.004), (x, .1, -.008), .064, .05, boot, RUBBER, k=.006); s.ring((x, .335, -.004), .06, .005, "39402f", RUBBER, hy=.01)
        elif civ: s.cap((x, .24, -.004), (x, .14, -.006), .056, .05, pan, k=.02, **C, **F); s.cap((x, .13, -.008), (x, .07, -.008), .04, .04, boot, RUBBER, k=.01)
        else:
            s.ell((x, .215, -.004), (.071, .035, .071), pan, k=.012, **C, fold=.004, ff=(40, 20, 40)); s.cap((x, .21, -.006), (x, .08, -.01), .053, .047, boot, RUBBER, k=.01)
            for i in range(4): s.cap((x - .022, .1 + i * .026, .043 + (.02 if i == 0 else 0)), (x + .022, .1 + i * .026, .043 + (.02 if i == 0 else 0)), .0045, .0045, "0f0e0c", CLOTH)
            s.ell((x, .495, .062), (.052, .068, .026), "2e3027", RUBBER, k=.004); s.ring((x, .47, .006), .068, .004, "2a2b22", CLOTH, hy=.009)
        s.ell((x, .055, .035), (.046, .048, .1), boot, RUBBER, k=.03); s.ell((x, .05, .085), (.045, .038, .052), boot, RUBBER, k=.02); s.box((x, .016, .033), (.047, .017, .125), .014, "0d0c0b", RUBBER, k=.003); s.box((x, .02, -.055), (.038, .022, .03), .008, "0d0c0b", RUBBER)
    if not civ:
        s.tag = "torso"; s.ring((0, 1.03, -.003), .158, .009, "26241c", CLOTH, sz=.79, hy=.022); s.box((0, 1.03, .127), (.026, .02, .006), .004, "33332c", METAL)
        s.tag = "chest"
        if cls == "explorador":
            for x in (-1, 1): s.cap((x * .1, 1.5, .06), (x * .105, 1.24, .125), .013, .013, vest, CLOTH, sq=(1.6, .5)); s.cap((x * .1, 1.51, .05), (x * .1, 1.5, -.08), .013, .013, vest, CLOTH, sq=(1.6, .6))
            for i in range(-2, 3): s.box((i * .062, 1.19, .135 - .006 * i * i), (.027, .048, .02), .009, vest, CLOTH, R=rot(0, i * .22), fold=.0015, ff=(40, 40, 40)); s.box((i * .062, 1.225, .14 - .006 * i * i), (.029, .016, .021), .006, "4d4330", CLOTH, R=rot(0, i * .22))
        else:
            for z in (1, -1): s.box((0, 1.33, z * .128), (.138, .152, .021), .016, vest, CLOTH, bend=z * 1.6, fold=.0015, ff=(30, 30, 30))
            s.ring((0, 1.23, 0), .178, .011, vest, CLOTH, sz=.78, hy=.055)
            for x in (-1, 1): s.cap((x * .098, 1.46, .12), (x * .098, 1.553, .03), .017, .02, vest, CLOTH, sq=(1.7, .7), k=.01); s.cap((x * .098, 1.553, .03), (x * .098, 1.47, -.12), .02, .017, vest, CLOTH, sq=(1.7, .7), k=.01)
            for i in range(4): s.box((0, 1.395 + i * .024, .151), (.105, .0055, .003), .002, tuple(c * .8 for c in (int(vest[0:2], 16) / 255, int(vest[2:4], 16) / 255, int(vest[4:], 16) / 255)), CLOTH, bend=1.6)
            for i in (-1, 0, 1):
                s.box((i * .083, 1.235, .166 - .012 * abs(i)), (.036, .068, .021), .01, vest, CLOTH, R=rot(0, i * .15), fold=.0012, ff=(40, 40, 40)); s.box((i * .083, 1.283, .172 - .012 * abs(i)), (.038, .024, .021), .007, tuple(min(1, int(vest[j:j + 2], 16) / 255 * 1.12) for j in (0, 2, 4)), CLOTH, R=rot(0, i * .15)); s.box((i * .083, 1.262, .194 - .012 * abs(i)), (.007, .012, .003), .002, "22221d", RUBBER, R=rot(0, i * .15))
            for x in (-1, 1): s.box((x * .182, 1.2, .01), (.022, .06, .042), .012, vest, CLOTH, fold=.0012, ff=(40, 40, 40))
            s.box((-.095, 1.415, .158), (.02, .034, .013), .005, "1d1e1a", RUBBER, bend=1); s.cap((-.095, 1.44, .158), (-.095, 1.49, .15), .004, .003, "1d1e1a", RUBBER)
            if gue:
                for i in range(26 if cls == "ametralladorista" else 0): t = i / 25; q = np.array([.13 - .27 * t, 1.5 - .36 * t, .125 + .05 * np.sin(t * 3.14)]); s.cap(q, q + [.013, .026, .002], .0062, .004, "a87a2c", METAL)
            else: s.ell((.1, 1.36, .162), (.02, .026, .02), "3a4228", PAINT); s.cyl((.1, 1.38, .162), (.1, 1.4, .162), .009, "8a8a7c", METAL)
        # mochila
        big = {"asalto": 1., "explosivos": 1.12, "enfermera": 1.08, "tirador": .85, "explorador": .7, "combatiente": .95, "ametralladorista": 1.05, "comandante": .8, "patrullero": .75, "sicario": .55, "capataz": .6}[cls]
        by = 1.3; bz = -.17 - .085 * big
        s.box((0, by, bz), (.145 * big, .19 * big, .08 * big), .055, pack, CLOTH if gue else CAMO, fold=.006, ff=(16, 24, 16)); s.box((0, by + .165 * big, bz - .004), (.15 * big, .045, .088 * big), .035, pack, CLOTH, fold=.004, ff=(18, 24, 18), k=.01)
        s.box((0, by - .06, bz - .088 * big), (.1 * big, .085 * big, .032), .022, pack, CLOTH, fold=.004, ff=(24, 24, 24), k=.006)
        for x in (-1, 1): s.box((x * .06 * big, by + .02, bz - .083 * big), (.0085, .15 * big, .006), .003, "2a291f", CLOTH); s.box((x * .06 * big, by + .09, bz - .1 * big), (.013, .014, .006), .003, "1b1b18", RUBBER)
        s.cap((-.17 * big, by + .245 * big, bz + .01), (.17 * big, by + .245 * big, bz + .01), .048, .048, "6f6a4a" if not gue else "57482e", CLOTH, fold=.004, ff=(14, 40, 40)); [s.ring((0, 0, 0), .01, .001) for _ in ()]
        if cls in ("asalto", "comandante"): s.box((.135 * big, by + .02, bz), (.026, .1, .036), .008, "2a2d22", METAL); s.cap((.135 * big, by + .1, bz), (.16 * big, 1.60, bz - .015), .0052, .0045, "141412", RUBBER)
        if cls == "enfermera":
            s.box((0, by - .06, bz - .124 * big), (.062, .062, .004), .003, "dcd7c9", CLOTH); s.box((0, by - .06, bz - .127 * big), (.045, .014, .005), .002, "a32018", CLOTH); s.box((0, by - .06, bz - .127 * big), (.014, .045, .005), .002, "a32018", CLOTH)
        if cls == "explosivos": s.cyl((-.165, 1.12, bz), (-.165, 1.5, bz), .019, "55583f", METAL); s.cap((-.165, 1.5, bz), (-.165, 1.57, bz + .02), .008, .008, "1d1e1a", RUBBER); s.cyl((-.165, 1.1, bz), (-.165, 1.125, bz), .055, "2b2d24", METAL)
        s.tag = "pelvis"; s.box((-.185, .98, .0), (.024, .06, .045), .014, vest, CLOTH, fold=.0015, ff=(40, 40, 40)); s.box((.18, .985, -.04), (.026, .05, .05), .018, vest, CLOTH, fold=.0015, ff=(40, 40, 40)); s.ell((.12, .985, -.13), (.05, .062, .035), "4a4f35", CLOTH, k=.01)
        if not gue: s.box((-.19, .84, .02), (.018, .06, .034), .01, "1f201b", RUBBER); s.cap((-.195, .9, .0), (-.195, .885, .045), .012, .011, "141412", METAL)
    elif cls == "civil0":                                                                         # ruana
        s.tag = "torso"; s.ring((0, 1.055, -.003), .155, .009, "7e2a26", CLOTH, sz=.8, hy=.045, fold=.003, ff=(30, 60, 30)); s.box((0, 1.25, .116), (.075, .12, .006), .004, "7e2a26", CLOTH, bend=1.5, fold=.003, ff=(24, 20, 24))
        for x in (-1, 1): s.cap((x * .068, 1.35, .118), (x * .075, 1.545, .03), .011, .011, "7e2a26", CLOTH, sq=(1.4, .5))
        s.ell((0, 1.545, .0), (.078, .026, .074), "d0a040", CLOTH, k=.006, fold=.004, ff=(30, 55, 30))
        s.tag = "pelvis"; s.box((0, .90, .108), (.135, .15, .008), .006, "7e2a26", CLOTH, bend=2.2, fold=.005, ff=(26, 8, 26)); s.box((0, .775, .115), (.137, .012, .009), .004, "d0a040", CLOTH, bend=2.2); s.box((.05, .93, .122), (.05, .05, .006), .005, "93352f", CLOTH, bend=1)
    else:
        s.tag = "torso"; s.ring((0, 1.03, -.003), .158, .008, "3a2618", RUBBER, sz=.79, hy=.018); s.box((0, 1.03, .127), (.022, .017, .005), .003, "a88a45", METAL)
        for i in range(6): s.ell((0, 1.12 + i * .072, .113 + .012 * np.sin(i * .7)), (.007, .007, .012), "e6e0d0", PAINT)
        s.box((.075, 1.38, .112), (.036, .042, .01), .006, "7e96a3", CLOTH, k=.004); s.cap((.07, 1.42, .124), (.07, 1.44, .124), .004, .004, "1c3c8c", PAINT)
    # manos y cuello no se mezclan con el tronco: los brazos abiertos ya los separan
    return s.mesh(19000)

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
        else:
            q = n.rstrip("2")
            if q != n: P[q] = P[n]; (FEM.discard if q in FEM else FEM.add)(q)
            m = merge([body(q), head(q)]); b, w = weights(m); save("chr_" + n, m, b, w)
