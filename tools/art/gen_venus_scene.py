"""Cenário de VÊNUS a partir das artes enviadas:
  - background_venus.png  -> bg_scene.png (espelhado 2x: repete sem emenda no parallax)
  - blocos_e_plataformas_venus.png -> props (rochas, cristais, pilares, arco, caixas, espinho de rocha, planta, rocha de lava)
Saída: assets/environments/venus/backgrounds/bg_scene.png e assets/environments/venus/props/*.png"""
import os, sys
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus")
PROPS = os.path.join(ROOT, "props")
U = "/mnt/user-data/uploads/"


def make_bg():
    im = Image.open(U + "background_venus.png").convert("RGB")
    h = 1240                                   # mais alto que a tela (1080) para o parallax vertical
    w = round(im.width * h / im.height)
    im = im.resize((w, h), Image.LANCZOS)
    wide = Image.new("RGB", (w * 2, h))
    wide.paste(im, (0, 0))
    wide.paste(ImageOps.mirror(im), (w, 0))    # espelha => emenda perfeita nas duas pontas
    wide.save(os.path.join(ROOT, "backgrounds", "bg_scene.png"))
    print("bg", wide.size)


def extract():
    a = np.array(Image.open(U + "blocos_e_plataformas_venus.png").convert("RGBA"))
    m = a[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=4))
    comps = []
    for i, s in enumerate(ndi.find_objects(lab)):
        area = int((lab[s] == i + 1).sum())
        if area > 2500:
            comps.append((s, lab == i + 1))
    rows = {0: [], 1: [], 2: [], 3: []}
    for s, mk in comps:
        cy = (s[0].start + s[0].stop) / 2
        rows[0 if cy < 300 else 1 if cy < 540 else 2 if cy < 780 else 3].append((s, mk))
    for k in rows:
        rows[k].sort(key=lambda t: t[0][1].start)
    print("por linha:", [len(rows[k]) for k in range(4)])

    def grab(c):
        s, mk = c
        sub = a[s].copy()
        sub[..., 3] = np.where(mk[s], sub[..., 3], 0)
        ys, xs = np.where(sub[..., 3] > 10)
        return Image.fromarray(sub[ys.min():ys.max() + 1, xs.min():xs.max() + 1])

    def save(name, c, width):
        im = grab(c)
        im = im.resize((width, max(1, round(im.height * width / im.width))), Image.LANCZOS)
        im.save(os.path.join(PROPS, name + ".png"))

    r1, r2, r3, r4 = rows[0], rows[1], rows[2], rows[3]
    save("crate_a", r2[0], 64); save("crate_b", r2[1], 84)
    save("tech_pillar", r2[5], 96); save("tech_arch", r2[4], 330)
    save("rock_spire", r3[5], 130)
    save("rock_large", r4[0], 230); save("rock_medium", r4[3], 150); save("rock_small", r4[2], 96)
    save("dust_mound", r4[3], 170)
    save("crystal_cyan", r4[1], 120); save("crystal_violet", r4[1], 150); save("crystal_cyan_big", r4[1], 200)
    save("lava_rock", r4[5], 120); save("plant", r4[6], 96)
    save("stairs_block", r3[2], 200)
    print("props salvos")


if __name__ == "__main__":
    make_bg()
    extract()
