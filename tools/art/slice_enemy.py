"""Recorta a cartela do monstro vulcânico em frames (700x320, centro do corpo em x=260, pés em y=300).
Uso: python tools/art/slice_enemy.py <cartela.png>   ->  assets/characters/enemies/lava/lava_*.png
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CW, CH, CX, FEET, K = 700, 320, 260, 300, 0.8
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "enemies", "lava")
os.makedirs(OUT, exist_ok=True)


def comps(a):
    m = a[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=7))
    res = []
    for i, s in enumerate(ndi.find_objects(lab)):
        area = int((lab[s] == i + 1).sum())
        if area > 20000:
            res.append((s, lab == i + 1))
    return res


def make(a, s, mask):
    sub = a[s].copy()
    sub[..., 3] = np.where(mask[s], sub[..., 3], 0)
    ys, xs = np.where(sub[..., 3] > 12)
    sub = sub[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    # centro do CORPO = centróide dos pixels escuros (a chama é clara e não conta)
    lum = sub[..., :3].astype(float).mean(-1)
    body = (sub[..., 3] > 200) & (lum < 105)
    bx = np.where(body.any(axis=0))[0]
    cx = float(np.mean(np.where(body)[1])) if body.any() else sub.shape[1] / 2
    im = Image.fromarray(sub, "RGBA")
    im = im.resize((max(1, round(im.width * K)), max(1, round(im.height * K))), Image.LANCZOS)
    cx *= K
    canvas = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    canvas.alpha_composite(im, (int(round(CX - cx)), FEET - im.height))
    return canvas


def main(path):
    a = np.array(Image.open(path).convert("RGBA"))
    cs = comps(a)
    rows = {}
    for s, m in cs:
        cy = (s[0].start + s[0].stop) / 2
        if cy > 820:
            continue
        rows.setdefault(int(cy // 215), []).append((s, m))
    ordered = [sorted(rows[k], key=lambda t: t[0][1].start) for k in sorted(rows)]
    names = {}
    r1, r2, r3, r4 = ordered[0], ordered[1], ordered[2], ordered[3]
    for i, c in enumerate(r1[:6]): names[f"walk_{i:02d}"] = c
    for i, c in enumerate(r2[:6]): names[f"run_{i:02d}"] = c
    names["windup_00"], names["fire_00"], names["fire_01"] = r3[0], r3[1], r3[2]
    names["lunge_00"], names["hurt_00"] = r3[3], r3[4]
    for i, c in enumerate(r4[:4]): names[f"die_{i:02d}"] = c
    for n, (s, m) in names.items():
        make(a, s, m).save(os.path.join(OUT, f"lava_{n}.png"))
    print(len(names), "frames:", sorted(names))


if __name__ == "__main__":
    main(sys.argv[1])
