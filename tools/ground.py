"""Convierte texturas escaneadas de Poly Haven (CC0) al formato del juego, igualando el color medio de cada capa.
Uso: python ground.py <carpeta con *_d.jpg, *_n.jpg, *_r.jpg, *_a.jpg y *_h.jpg>"""
import sys, os, io, numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets"); D = sys.argv[1]
# capa: textura, color medio (sRGB) y cuánto se acerca a él
MAP = {"grass": ("leafy_grass", (82, 93, 45), .75), "dirt": ("brown_mud_dry", (137, 104, 73), .8), "litter": ("forest_leaves_03", (91, 73, 40), .7), "concrete": ("concrete_floor_worn_001", (162, 155, 137), .9), "plaster": ("white_rough_plaster", (228, 216, 192), .9),
       "bark": ("bark_willow", (106, 90, 67), .85), "rock": ("rock_face_03", (112, 112, 99), .9), "wood": ("rough_wood", (118, 86, 54), .85), "clay": ("clay_plaster", (154, 80, 48), .95)}
def lin(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def srgb(c): c = np.clip(c, 0, 1); return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
def im(n, k, mode): return np.asarray(Image.open(f"{D}/{n}_{k}.jpg").convert(mode).resize((1024, 1024), Image.LANCZOS)) / 255.
def put(n, a): b = io.BytesIO(); Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(b, "PNG"); open(f"{OUT}/{n}.dat", "wb").write(b.getvalue())
for k, (n, goal, f) in MAP.items():
    c = lin(im(n, "d", "RGB")); g = lin(np.array(goal) / 255.); c = c * (1 + f * (g / c.mean((0, 1)) - 1)); h = im(n, "h", "L"); h = (h - h.min()) / max(np.ptp(h), 1e-6); nr = im(n, "n", "RGB")
    put(k + "_a", np.dstack([srgb(c), h])); put(k + "_n", np.dstack([nr[:, :, 0], 1 - nr[:, :, 1], im(n, "r", "L"), im(n, "a", "L")])); print(k, flush=True)
