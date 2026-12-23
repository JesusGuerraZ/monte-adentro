"""Efectos y música sintetizados. Escribe assets/snd_*.dat: PCM mono de 16 bits a 32 kHz."""
import sys, os, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets"); r = np.random.default_rng(11)
T = lambda d: np.arange(int(d * SR)) / SR
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
    return sosfilt(butter(o, lo or hi, "high" if lo else "low", fs=SR, output="sos"), x)
N = lambda d: r.normal(size=int(d * SR))
def ir(d, bright=5000): t = T(d); return filt(N(d) * np.exp(-t * 6.5 / d), hi=bright)
def wet(x, d=1.2, k=.25, bright=4000): t = ir(d, bright); y = fftconvolve(x, t / np.sqrt((t ** 2).sum())); y[:len(x)] += x / max(k, 1e-6) * 1.0; return y * k
def pad(*xs):
    n = max(map(len, xs)); return sum(np.pad(x, (0, n - len(x))) for x in xs)
def at(x, d): return np.concatenate([np.zeros(int(d * SR)), x])
def save(n, x, peak=.9, loop=False):
    x = x - x.mean(); x = np.tanh(x / np.abs(x).max() * 1.5); x = x / np.abs(x).max() * peak
    if not loop: k = min(400, len(x)); x[-k:] *= np.linspace(1, 0, k)
    (x * 32767).astype("<i2").tofile(os.path.join(OUT, "snd_%s.dat" % n)); print(n, round(len(x) / SR, 2), flush=True)
def shot(body, crack, tail, lp):
    t = T(.35); x = filt(N(.35), hi=lp) * np.exp(-t * crack) * 1.4 + np.sin(2 * np.pi * (body * t + 40 * (1 - np.exp(-t * 30)) / 30 * 4)) * np.exp(-t * 16) * 1.3 + filt(N(.35), lo=3500) * np.exp(-t * 90) * 1.2
    return wet(x, tail, .42, 2600)
def thump(f, d, k): t = T(d); return np.sin(2 * np.pi * (f * t + f * 1.8 * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * k)
def marimba(f, d=1.3, a=1.): t = T(d); return a * (np.sin(2 * np.pi * f * t) * np.exp(-t * 4.2) + .35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 13) + .12 * np.sin(2 * np.pi * f * 9.5 * t) * np.exp(-t * 30) + .05 * filt(N(d), hi=2500) * np.exp(-t * 120))
def tiple(f, d=1.6, a=1.):   # cuerda pulsada (Karplus-Strong)
    n = int(d * SR); p = int(SR / f); b = filt(r.uniform(-1, 1, p + 8), hi=5200)[8:]; o = np.empty(n)
    for i in range(0, n, p): m = min(p, n - i); o[i:i + m] = b[:m]; b = .996 * .5 * (b + np.roll(b, 1))
    return a * o
def drum(f=78, a=1.): return a * (thump(f, .7, 7) + .25 * filt(N(.7), hi=900) * np.exp(-T(.7) * 40))
def guasa(a=1.): t = T(.16); return a * filt(N(.16), lo=4500) * np.exp(-t * 26) * np.minimum(1, t * 90)
def put(buf, x, s): i = int(s * SR) % len(buf); idx = (i + np.arange(len(x))) % len(buf); np.add.at(buf, idx, x)
def fx():
    save("shot", shot(120, 30, .9, 5000)); save("ak", shot(95, 24, 1.0, 3800)); save("mg", shot(80, 27, .8, 3300)); save("big", shot(62, 13, 2.2, 4200))
    t = T(1.6); save("boom", wet(filt(N(1.6), hi=900) * np.exp(-t * 4) * 2 + np.sin(2 * np.pi * (34 * t + 60 * (1 - np.exp(-t * 9)) / 9)) * np.exp(-t * 3) * 1.6 + filt(N(1.6), lo=2500) * np.exp(-t * 28) * .7, 2.4, .5, 1500))
    save("hit", pad(thump(95, .3, 20) * 1.2, filt(N(.18), lo=500, hi=2400) * np.exp(-T(.18) * 38))); save("crit", pad(wet(thump(58, .8, 6) * 1.6, 1.5, .4, 1600), filt(N(.2), lo=700, hi=3800) * np.exp(-T(.2) * 30), .25 * marimba(1244, .9)))
    save("hurt", wet(pad(thump(70, .5, 9) * 1.5, filt(N(.25), lo=250, hi=1400) * np.exp(-T(.25) * 16) * 1.2), 1.0, .5, 1200)); t = T(2.2); save("ring", (np.sin(2 * np.pi * 3150 * t) + .5 * np.sin(2 * np.pi * 3163 * t)) * np.exp(-t * 1.8) * np.minimum(1, t * 30), .35)
    save("heart", pad(thump(48, .3, 16), at(thump(42, .3, 16) * .75, .2)), .9); save("whiz", filt(N(.22), lo=1800, hi=5200) * np.sin(np.pi * T(.22) / .22) ** 3, .5)
    save("ric", wet(np.sin(2 * np.pi * (2600 * T(.4) - 1700 * T(.4) ** 2)) * np.exp(-T(.4) * 9) + filt(N(.4), lo=2500) * np.exp(-T(.4) * 60), .7, .4), .5)
    save("fall", pad(thump(70, .4, 14), at(filt(N(.3), hi=1200) * np.exp(-T(.3) * 14), .05), at(thump(60, .3, 18) * .6, .16))); save("ui", marimba(880, .12) , .35); save("ok", pad(marimba(587, .5), at(marimba(880, .6), .07)), .45); save("no", pad(marimba(196, .3), at(marimba(185, .3), .06)), .5)
    for i in range(3): t = T(.12); save("step%d" % i, filt(N(.12), lo=180 + 60 * i, hi=1500 + 500 * i) * np.exp(-t * 42) + .4 * filt(N(.12), lo=3000) * np.exp(-((t - .03) * 60) ** 2), .5)
    save("reload", pad(filt(N(.06), lo=1500) * np.exp(-T(.06) * 90), at(filt(N(.08), lo=900) * np.exp(-T(.08) * 70), .22), at(filt(N(.09), lo=1800) * np.exp(-T(.09) * 60) * 1.4, .42)), .55)
    save("alert", wet(pad(drum(62, 1.4), .5 * tiple(146.8, .9), .5 * tiple(155.6, .9)), 1.6, .45, 2200), .8); save("good", wet(pad(marimba(392), at(marimba(494), .1), at(marimba(587), .2), at(marimba(784), .3)), 1.2, .4), .6)
    save("sting", wet(pad(drum(50, 1.6), at(drum(50, 1.1), .28), at(tiple(110, 2) + tiple(164.8, 2) * .8 + tiple(220, 2) * .6, .0)), 2.6, .5, 2600), .85); save("sad", wet(pad(marimba(330, 2), at(marimba(294, 2), .5), at(marimba(247, 2.4), 1.), at(tiple(123.5, 2.5) * .7, 1.)), 2.5, .4), .6)
    t = T(.5); save("chop", filt(N(.5), hi=900) * np.maximum(0, np.sin(2 * np.pi * 12 * t)) ** 3 + .5 * np.sin(2 * np.pi * 48 * t), .6, True)
    t = T(.9); save("shout", sum(np.sin(2 * np.pi * (170 + 25 * np.sin(6 * t)) * h * t) * a for h, a in ((1, .5), (2, .8), (3, 1), (4, .7), (6, .4))) * np.maximum(0, np.sin(np.pi * t / .9)) ** .6 * (.55 + .45 * np.sin(2 * np.pi * 5 * t)), .0 + .3)
def amb(n):
    d = 12; t = T(d); w = filt(N(d), hi=420) * (.6 + .4 * np.sin(2 * np.pi * t / d)) * .9; x = w * (2.4 if n == "paramo" else .7)
    if n in ("dia", "selva"):
        for i in range(26 if n == "selva" else 18): f = r.uniform(1900, 4200); q = T(.16); c = np.sin(2 * np.pi * (f * q + r.uniform(-2500, 2500) * q * q)) * np.sin(np.pi * q / .16) * r.uniform(.05, .22); s = r.uniform(0, d); [put(x, c, s + k * .21) for k in range(r.integers(1, 5))]
    if n in ("noche", "selva"):
        x += filt(N(d), lo=4300, hi=5200, o=3) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 11 * t))) * (.5 + .5 * np.sin(2 * np.pi * t * 5 / d)) * .3
        for i in range(16): q = T(.09); put(x, np.sin(2 * np.pi * 1250 * q) * np.sin(np.pi * q / .09) * .13, i * .75 + r.uniform(-.05, .05))
    if n == "selva": x += filt(N(d), lo=900, hi=7000) * .35          # lluvia
    k = SR // 2; x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save("amb_" + n, x[:-k], .5, True)
def music(n):
    """calma: tiple y marimba en re menor; combate: currulao en 6/8; duelo y final para las escenas."""
    n2f = lambda m: 440 * 2 ** ((m - 69) / 12)
    if n == "combate":
        b = 60 / 152; bars = 12; d = bars * 6 * b / 2 * 1; e = b / 2; x = np.zeros(int(bars * 12 * e / 2 * SR) * 2); L = len(x) / SR; steps = int(round(L / e))
        ost = [62, 69, 65, 69, 62, 67, 64, 67, 60, 65, 62, 57]
        for i in range(steps):
            bar = i // 12; k = i % 12
            if k in (0, 6): put(x, drum(56, 1.5), i * e)
            if k in (3, 5, 9, 10): put(x, drum(98, .62), i * e)
            put(x, guasa(.34 if k % 3 == 0 else .16), i * e)
            m = ost[k] + (0, 0, -2, 3)[bar // 2 % 4]
            if (k % 2 == 0 or k in (3, 9)) and bar >= 2: put(x, marimba(n2f(m), .8, .3), i * e)
            if k in (0, 4, 7) and bar >= 4: put(x, marimba(n2f(m + 12), .7, .16), i * e)
            if k == 0: put(x, tiple(n2f(38 + (0, 0, -2, 3)[bar // 2 % 4]), 2.0, .8), i * e)
    else:
        ch, tp, mel = {"calma": ([(50, 57, 62, 65), (46, 53, 58, 62), (43, 50, 58, 62), (45, 52, 57, 61)], 74, [74, 0, 72, 69, 0, 70, 69, 65, 67, 0, 65, 62, 64, 0, 61, 0]),
                       "duelo": ([(50, 57, 65), (48, 55, 63), (46, 53, 62), (45, 52, 61)], 52, [69, 0, 0, 67, 0, 0, 65, 0, 64, 0, 0, 61, 0, 0, 62, 0]),
                       "final": ([(43, 50, 59, 62), (50, 57, 62, 66), (40, 47, 55, 59), (48, 55, 60, 64)], 84, [74, 0, 71, 74, 78, 0, 76, 74, 71, 0, 67, 71, 72, 74, 76, 0])}[n]
        b = 60 / tp; x = np.zeros(int(b * 4 * 8 * SR)); 
        for bar in range(8):
            c = ch[bar % 4]; s = bar * 4 * b
            for k in range(8): put(x, tiple(n2f(c[(0, 2, 1, 3, 2, 1, 3, 2)[k] % len(c)] + (12 if k % 3 else 0)), 2.2, .5 if k else .85), s + k * b / 2 + r.uniform(0, .008))
            for q in c: t = T(4 * b + 1); put(x, .05 * (np.sin(2 * np.pi * n2f(q + 12) * t) + np.sin(2 * np.pi * n2f(q + 12) * 1.004 * t)) * np.sin(np.pi * t / t[-1]) ** .7, s)
            for k in range(4):
                m = mel[(bar % 4) * 4 + k]
                if m and (bar >= 4 or n != "calma"): put(x, marimba(n2f(m), 1.6, .34), s + k * b)
            if n == "final": put(x, drum(60, .8), s); put(x, drum(98, .4), s + 2.5 * b)
    t = ir(2.0, 3500); t /= np.sqrt((t ** 2).sum()); y = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(np.pad(t, (0, len(x) - len(t)))), len(x)); save("mus_" + n, x + .28 * y, .75, True)
if __name__ == "__main__":
    fx(); [amb(n) for n in ("dia", "noche", "selva", "paramo")]; [music(n) for n in ("calma", "combate", "duelo", "final")]
