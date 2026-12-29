"""Banco de sonido a partir de grabaciones CC0. Escribe assets/audio. Uso: python sonido.py <carpeta de descargas>. Requiere numpy, scipy y ffmpeg. Ver CREDITOS.md."""
import sys, os, glob, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from scipy.io import wavfile
D = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio"); SR = 44100; rnd = np.random.default_rng(5); os.makedirs(OUT, exist_ok=True)
GUN = D + "/fire/x/Prepared SFX Library/"; OGA = D + "/oga/f/"; SND = D + "/snd/"
def load(p, a=None, d=None):
    c = ["ffmpeg", "-v", "error"] + (["-ss", str(a)] if a is not None else []) + (["-t", str(d)] if d else []) + ["-i", p, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]; return np.frombuffer(subprocess.run(c, capture_output=True, check=True).stdout, "<f4").reshape(-1, 2).astype(float)
def f(x, lo=None, hi=None, o=2): return sosfilt(butter(o, [lo, hi] if lo and hi else lo or hi, "band" if lo and hi else ("high" if lo else "low"), fs=SR, output="sos"), x, axis=0)
def onset(x, k=.3): e = np.abs(x).max(1); return max(0, int(np.argmax(e > e.max() * k)) - int(.004 * SR))
def fade(x, a=.002, b=.15): n, m = int(a * SR), min(len(x), int(b * SR)); x = x.copy(); x[:n] *= np.linspace(0, 1, n)[:, None]; x[-m:] *= np.linspace(1, 0, m)[:, None] ** 2; return x
def pitch(x, r): return resample_poly(x, 1000, int(1000 * r), axis=0)
def mix(*q):
    n = max(int(t * SR) + len(x) for x, t, g in q); y = np.zeros((n, 2))
    for x, t, g in q: i = int(t * SR); y[i:i + len(x)] += x / np.abs(x).max() * g
    return y
def noise(d): return rnd.normal(size=(int(d * SR), 1)) * [1, 1]
def T(d): return np.arange(int(d * SR))[:, None] / SR
def thump(fr, d, k): t = T(d); return np.sin(2 * np.pi * (fr * t + fr * 1.8 * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * k) * [1, 1]
def room(x, d=1.8, k=.25, hi=2500): r = f(noise(d) + noise(d)[::-1] * [1, -1], hi=hi) * np.exp(-T(d) * 5 / d); y = fftconvolve(x, r / np.sqrt((r ** 2).sum(0)), axes=0); y *= k; y[:len(x)] += x; return y
def save(n, x, peak=.9, drive=1.): x = np.tanh(x / np.abs(x).max() * drive) / np.tanh(drive) * peak; wavfile.write(f"{OUT}/{n}.wav", SR, (x * 32767).astype("<i2")); print(n, round(len(x) / SR, 2), flush=True)
def song(n, x, rms=.11): x = x * rms / np.sqrt((x ** 2).mean()); x = np.tanh(x); p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-b:a", "128k", f"{OUT}/{n}.mp3"], input=x.astype("<f4").tobytes(), check=True); print(n, round(len(x) / SR, 1), flush=True)
def loop(x, k=2.): m = int(k * SR); r = np.linspace(0, 1, m)[:, None]; x = x.copy(); x[:m] = x[:m] * np.sqrt(r) + x[-m:] * np.sqrt(1 - r); return x[:-m]

def guns():
    # archivo, instantes de disparos sueltos, tono y duración
    for n, src, ts, r, d in (("shot", ["AR-15/D_24P", "AR-15/D_32P"], [[.45, 3.82], [.6, 5.55]], 1., 1.5), ("ak", ["AK-47/C_28P"], [[.52, 3.16, 5.93, 9.06]], 1., 1.5), ("mg", ["SKS/U_14P"], [[3.48, 6.66, 10.12, 13.2]], .93, 1.3), ("big", ["Tikka/W_24P", "Mosin Nagant/M_21P"], [[.66, 5.28], [.94, 4.92]], .94, 2.8)):
        i = 0
        for p, l in zip(src, ts):
            for t in l: x = load(GUN + p + ".wav", t, d + .4); x = f(x[onset(x):][:int(d * SR)], lo=35); x = pitch(x, r); y = mix((x, 0, 1), (thump(62, .3, 16), 0, .30)); save(f"{n}{i}", fade(y, .0005, d * .5), .92, 1.9); i += 1
def foley():
    b = [load(p) for p in sorted(glob.glob(OGA + "bang/**/cannon_0*.ogg", recursive=True))]
    for i in range(2): x = b[i][onset(b[i], .1):]; save(f"boom{i}", fade(room(mix((x, 0, 1), (pitch(x, .55), .01, .9), (thump(34, 1.4, 3), 0, .8), (f(noise(1.6), hi=700) * np.exp(-T(1.6) * 4), 0, .5)), 2.6, .3, 1400), .001, 1.2), .95, 2.2)
    cl = [load(p) for p in sorted(glob.glob(OGA + "owl/**/*blanket-movement*.wav", recursive=True))]; cl = [c[onset(c, .15):][:int(.6 * SR)] for c in cl]
    for i in range(3): save(f"hit{i}", fade(mix((thump(88, .25, 22), 0, 1), (f(cl[i], lo=250, hi=5000), 0, .8), (f(noise(.09), lo=500, hi=3000) * np.exp(-T(.09) * 60), 0, .5)), .001, .2), .85, 1.6); save(f"fall{i}", fade(mix((cl[i], 0, .7), (thump(58, .5, 11), .12, 1), (f(cl[(i + 1) % len(cl)], hi=2500), .16, .6), (thump(74, .3, 18), .30, .5)), .005, .3), .8, 1.4)
    save("crit", fade(room(mix((thump(50, .9, 5), 0, 1), (f(cl[0], lo=300, hi=6000), 0, .8), (pitch(b[2][onset(b[2]):][:int(1. * SR)], .7), 0, .5)), 1.6, .3, 1500), .001, .8), .9, 1.8); save("hurt", fade(mix((thump(66, .5, 9), 0, 1), (f(cl[2], hi=1800), 0, .9)), .001, .3), .9, 1.6)
    for i, p in enumerate(sorted(glob.glob(SND + "p/**/Fantozzi-Sand*.ogg", recursive=True))): x = load(p); save(f"step{i}", fade(x[onset(x, .08):][:int(.45 * SR)], .001, .12), .5)
    rec = [load(OGA + f"rec{i}.wav") for i in (1, 2, 3)]
    for i, x in enumerate(rec[:2]): save(f"reload{i}", fade(x[onset(x, .1):], .001, .1), .6)
    k = rec[2][onset(rec[2], .2):]; click = fade(k[:int(.07 * SR)], .0005, .04); save("ui", f(click, lo=900), .22); save("ok", mix((click, 0, 1), (pitch(click, .7), .06, .8)), .42); save("no", fade(mix((f(pitch(click, .5), hi=1200), 0, 1), (f(pitch(click, .45), hi=1000), .1, .8)), .001, .05), .45)
    sq = lambda d: f(noise(d), lo=900, hi=3200) * np.minimum(1, T(d) * 200); tone = lambda h, d: np.sin(2 * np.pi * h * T(d)) * [1, 1]                         # radio: ráfaga de estática y tono
    save("good", fade(f(mix((sq(.05), 0, .5), (tone(1180, .07), .05, .5), (tone(1570, .09), .13, .5), (sq(.06), .23, .4)), lo=600, hi=3400), .001, .03), .32); save("shout", fade(f(mix((sq(.09), 0, .9), (tone(760, .1), .1, .3), (sq(.16), .5, .5)), lo=500, hi=3000), .001, .08), .4)
    low = pitch(b[3][onset(b[3], .1):], .5); save("alert", fade(room(mix((f(low, hi=900), 0, 1), (thump(41, 1.6, 2.6), 0, 1), (f(low, hi=600), .42, .6)), 2.4, .5, 900), .002, 1.2), .85, 1.6); save("sting", fade(room(mix((thump(36, 2.2, 1.8), 0, 1), (f(low, hi=1400), 0, 1), (f(low, hi=500), .55, .7), (f(low, hi=500), 1.1, .6)), 3., .6, 1100), .002, 1.6), .88, 1.7); save("sad", fade(room(mix((thump(39, 2., 1.6), 0, 1), (thump(39, 2., 1.8), .9, .6)), 3., .7, 500), .01, 1.8), .7)
    g = load(GUN + "Tikka/W_24P.wav", 5.28, 2.); x = f(g[onset(g):][:int(.25 * SR)], lo=2500); save("whiz0", fade(x * np.exp(-T(.25) * 26), .0005, .1), .5); w = f(noise(.2), lo=1500, hi=6500) * np.sin(np.pi * T(.2) / .2) ** 4; save("whiz1", w, .4)
def ambience():
    song("amb_dia", loop(load(SND + "dia.mp3", 20, 74)), .05); song("amb_noche", loop(f(load(SND + "noche.mp3", 60, 74), lo=120)), .045); song("amb_selva", loop(load(SND + "lluvia.mp3", 150, 74)), .06)
    n = f(noise(62), hi=520) * (1 + .6 * np.sin(2 * np.pi * T(62) / 15.5) + .3 * np.sin(2 * np.pi * T(62) / 6.2)) + .25 * f(noise(62), lo=500, hi=1400) * (1 + np.sin(2 * np.pi * T(62) / 10.33)) ** 2; song("amb_paramo", loop(n), .05)
def music():
    for n, p, a, d in (("calma", "lament.flac", 0, None), ("combate", "pursuit.wav", 0, None), ("duelo", "urgent.mp3", 0, None), ("final", "sunrise.wav", 0, None), ("sigilo", "wastes.ogg", 0, 150)): x = load(OGA + p, a, d); song("mus_" + n, loop(x) if n == "sigilo" else x, .1)
if __name__ == "__main__": [dict(guns=guns, foley=foley, ambience=ambience, music=music)[k]() for k in sys.argv[2:] or ("guns", "foley", "ambience", "music")]
