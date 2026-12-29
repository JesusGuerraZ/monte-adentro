"""Pasa los clips de la Universal Animation Library de Quaternius (CC0) al esqueleto de 13 huesos del juego. Escribe assets/anim.dat.
Uso: python anim.py <AnimationLibrary_Godot_Standard.glb> <UAL2_Standard.glb>
Formato: tamaño del índice (u32), índice JSON {clip: [primer cuadro, cuadros, velocidad en m/s]}, y por cuadro la pelvis (3) y 13 giros globales (x y z w) a 30 por segundo."""
import sys, os, json, struct, numpy as np
from scipy.spatial.transform import Rotation as Q, Slerp
A = np.radians(40); FPS = 30
WANT = [{"Idle_Loop": "quieto", "Idle_Talking_Loop": "habla", "Crouch_Idle_Loop": "agachado", "Crouch_Fwd_Loop": "sigilo", "Jog_Fwd_Loop": "trote", "Sprint_Loop": "carrera", "Pistol_Idle_Loop": "apunta", "Pistol_Reload": "recarga", "Hit_Chest": "golpe", "Hit_Head": "golpe2", "Death01": "muere", "Fixing_Kneeling": "cura", "Interact": "usa"}, {"Hit_Knockback": "empuja", "LayToIdle": "levanta", "OverhandThrow": "lanza"}]
N1 = dict(pelvis="DEF-hips", chest="DEF-spine.003", head="DEF-head", ual="DEF-upper_arm.L", fal="DEF-forearm.L", uar="DEF-upper_arm.R", far="DEF-forearm.R", thl="DEF-thigh.L", shl="DEF-shin.L", ftl="DEF-foot.L", thr="DEF-thigh.R", shr="DEF-shin.R", ftr="DEF-foot.R", hl="DEF-hand.L", hr="DEF-hand.R")
N2 = dict(pelvis="pelvis", chest="spine_03", head="Head", ual="upperarm_l", fal="lowerarm_l", uar="upperarm_r", far="lowerarm_r", thl="thigh_l", shl="calf_l", ftl="foot_l", thr="thigh_r", shr="calf_r", ftr="foot_r", hl="hand_l", hr="hand_r")
BONES = list(N1)[:13]; NEXT = dict(ual="fal", fal="hl", uar="far", far="hr", thl="shl", shl="ftl", thr="shr", shr="ftr")
def down_to(d): return Q.align_vectors([d], [[0, -1, 0]])[0]
def mine(n): sd = 1 if n.endswith("l") else -1; return np.array([sd * np.sin(A), -np.cos(A), 0]) if n[:2] in ("ua", "fa") else np.array([0, -1., 0])
class Lib:
    def __init__(s, p, names):
        b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; s.j = json.loads(b[20:20 + n]); s.b = b[28 + n:]; s.nodes = s.j["nodes"]; s.up = {c: i for i, q in enumerate(s.nodes) for c in q.get("children", [])}; ix = {q.get("name"): i for i, q in enumerate(s.nodes)}; s.ix = {k: ix[v] for k, v in names.items()}
        s.rest = s.world("A_TPose", [0.])
    def acc(s, i): a = s.j["accessors"][i]; v = s.j["bufferViews"][a["bufferView"]]; c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]; return np.frombuffer(s.b, "<f4", a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c).astype(float)
    def world(s, clip, ts):
        """{hueso: (posiciones, giros)} en el espacio del modelo para cada instante."""
        a = next(q for q in s.j["animations"] if q["name"] == clip); tr = {}
        for c in a["channels"]:
            if c["target"]["path"] == "scale": continue
            sm = a["samplers"][c["sampler"]]; t = s.acc(sm["input"])[:, 0]; v = s.acc(sm["output"]); v = v[1::3] if sm.get("interpolation") == "CUBICSPLINE" else v; tt = np.clip(ts, t[0], t[-1])
            tr[c["target"]["node"], c["target"]["path"]] = (Slerp(t, Q.from_quat(v))(tt) if len(t) > 1 else Q.from_quat(np.repeat(v, len(ts), 0))) if c["target"]["path"] == "rotation" else np.stack([np.interp(tt, t, v[:, k]) for k in range(3)], 1)
        memo = {}
        def g(i):
            if i in memo: return memo[i]
            q = s.nodes[i]; p = tr.get((i, "translation")); p = np.tile(q.get("translation", [0, 0, 0]), (len(ts), 1)).astype(float) if p is None else p; r = tr.get((i, "rotation")); r = Q.from_quat(np.tile(q.get("rotation", [0, 0, 0, 1]), (len(ts), 1))) if r is None else r; k = np.array(q.get("scale", [1, 1, 1]), float)
            if i in s.up: P, R, K = g(s.up[i]); p, r, k = P + R.apply(p * K), R * r, K * k
            memo[i] = (p, r, k); return memo[i]
        return {n: g(i)[:2] for n, i in s.ix.items()}
out = []; idx = {}; at = 0
for path, names, want in zip(sys.argv[1:3], (N1, N2), WANT):
    L = Lib(path, names); R = L.rest; foot = R["ftl"][0][0, 1]; k = .85 / (R["pelvis"][0][0, 1] - foot); al = {}
    for n in BONES:
        if n in NEXT: d = R[NEXT[n]][0][0] - R[n][0][0]; d /= np.linalg.norm(d); al[n] = R[n][1][0].inv() * Q.align_vectors([d], [mine(n)])[0] * down_to(mine(n))
        else: al[n] = R[n][1][0].inv()
    for src, name in want.items():
        a = next(q for q in L.j["animations"] if q["name"] == src); T = max(L.j["accessors"][s["input"]]["max"][0] for s in a["samplers"]); n = int(round(T * FPS)) + 1; ts = np.arange(n) / FPS; W = L.world(src, ts); p = W["pelvis"][0].copy(); p[:, 1] -= foot; p *= k; p[:, 1] += .08; loop = "Loop" in src
        if loop: p[:, [0, 2]] -= p[:, [0, 2]].mean(0)
        else: p[:, [0, 2]] -= p[0, [0, 2]]
        q = np.stack([(W[b][1] * al[b]).as_quat() for b in BONES], 1)
        for i in range(1, n): q[i] *= np.where((q[i] * q[i - 1]).sum(1, keepdims=True) < 0, -1, 1)
        f = np.stack([W["ftl"][0], W["ftr"][0]]) * k; v = np.diff(f[:, :, 2], axis=1) * FPS; low = f[:, 1:, 1] < f[:, :, 1].min() + .035; speed = float(-np.median(v[low])) if loop and low.any() else 0.
        out.append(np.c_[p, q.reshape(n, -1)]); idx[name] = [at, n, round(max(speed, 0), 3)]; at += n; print(name, n, "cuadros", idx[name][2], "m/s  pelvis", p[0].round(2), "->", p[-1].round(2))
h = json.dumps(idx).encode(); h += b" " * (-len(h) % 4); open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "anim.dat"), "wb").write(struct.pack("<I", len(h)) + h + np.concatenate(out).astype("<f4").tobytes())
