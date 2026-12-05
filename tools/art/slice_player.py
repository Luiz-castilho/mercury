"""Recorta os sprite sheets do astronauta em frames individuais (256x256, pés alinhados).

Uso:  python tools/art/slice_player.py <sheet_pulo.png> <sheet_corrida.png>
Saída: assets/characters/player/*.png  +  tools/art/player_manifest.json
Todos os frames ficam com os pés em (128, FEET_Y) para a troca de animação nunca "pular".
"""
import json, sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CANVAS = 256
FEET_Y = 244
STAND_H = 168          # altura do astronauta em pé dentro do canvas (px)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "player")


def load(path):
    return np.array(Image.open(path).convert("RGBA"))


def components(img, dil=6, min_area=3000):
    m = img[..., 3] > 60
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=dil))
    out = []
    for i, s in enumerate(ndi.find_objects(lab)):
        area = (lab[s] == i + 1).sum()
        if area >= min_area:
            out.append({"slice": s, "mask": lab == i + 1, "area": area})
    return out


def crop(img, mask, tight=True):
    """Recorta a região do componente (só pixels dentro da máscara dilatada)."""
    a = img.copy()
    a[..., 3] = np.where(mask, a[..., 3], 0)
    ys, xs = np.where(a[..., 3] > 20)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def body_only(img, dil=2):
    """Mantém só o maior componente (o astronauta) e joga fora poeira/respingos soltos."""
    m = img[..., 3] > 60
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=dil))
    sizes = ndi.sum(m, lab, range(1, n + 1))
    keep = lab == (int(np.argmax(sizes)) + 1)
    return keep


def visor_size(frame_rgba):
    """sqrt(área) do visor (azul-marinho escuro): mede o tamanho da cabeça do desenho."""
    r, g, b, a = [frame_rgba[..., i].astype(int) for i in range(4)]
    m = (a > 200) & (b >= r + 8) & ((r + g + b) < 300)
    lab, n = ndi.label(m)
    if n == 0:
        return 1.0
    sizes = ndi.sum(m, lab, range(1, n + 1))
    return float(np.sqrt(sizes.max()))


def place(frame_rgba, scale):
    h, w = frame_rgba.shape[:2]
    im = Image.fromarray(frame_rgba)
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    im = im.resize((nw, nh), Image.LANCZOS)
    a = np.array(im)
    al = a[..., 3].astype(float)
    ys, xs = np.mgrid[0:nh, 0:nw]
    cx = (xs * al).sum() / max(al.sum(), 1)
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    ox = int(round(CANVAS / 2 - cx))
    oy = FEET_Y - nh
    canvas.alpha_composite(im, (ox, oy)) if (0 <= ox and ox + nw <= CANVAS and oy >= 0) else _safe_paste(canvas, im, ox, oy)
    return canvas


def _safe_paste(canvas, im, ox, oy):
    tmp = Image.new("RGBA", (CANVAS * 3, CANVAS * 3), (0, 0, 0, 0))
    tmp.alpha_composite(im, (ox + CANVAS, oy + CANVAS))
    canvas.alpha_composite(tmp.crop((CANVAS, CANVAS, CANVAS * 2, CANVAS * 2)))


def main(jump_path, run_path):
    os.makedirs(OUT, exist_ok=True)
    s1, s2 = load(jump_path), load(run_path)

    # --- Sheet 2 (corrida etc.) ------------------------------------------------
    c2 = components(s2)
    for c in c2:
        c["cy"] = (c["slice"][0].start + c["slice"][0].stop) / 2
        c["cx"] = c["slice"][1].start
    rows = [[c for c in c2 if c["cy"] < 340], [c for c in c2 if 340 <= c["cy"] < 670], [c for c in c2 if c["cy"] >= 670]]
    rows = [sorted(r, key=lambda c: c["cx"]) for r in rows]
    run_comps = rows[0] + rows[1]                         # 12 frames; o último é o "tucked" (queda)
    front = rows[2]

    # altura de referência (astronauta em pé, de frente) -> fator único de escala
    ref = crop(s2, front[0]["mask"])
    k2 = STAND_H / ref.shape[0]

    # --- Sheet 1 (pulo / aterrissagem), mesma escala visual ----------------------
    c1 = components(s1, dil=2)
    for c in c1:
        c["cy"] = (c["slice"][0].start + c["slice"][0].stop) / 2
        c["cx"] = c["slice"][1].start
    top = sorted([c for c in c1 if c["cy"] < 420 and c["area"] > 20000], key=lambda c: c["cx"])
    bot = sorted([c for c in c1 if c["cy"] >= 600 and c["area"] > 20000], key=lambda c: c["cx"])
    # sheet 1 foi desenhada em outra escala: iguala o tamanho do visor ao da corrida
    v2 = np.median([visor_size(crop(s2, c["mask"])) for c in run_comps[:11]])
    v1 = np.median([visor_size(crop(s1, c["mask"])) for c in top[:1] + bot[2:5]])
    k1 = k2 * v2 / v1
    print("visor corrida=%.1f  pulo=%.1f  k2=%.3f  k1=%.3f" % (v2, v1, k2, k1))

    frames = {}

    # corrida
    for i, c in enumerate(run_comps[:11]):
        frames[f"run_{i:02d}"] = place(crop(s2, c["mask"]), k2)
    # queda (pose "encolhida" do fim da linha 2)
    frames["fall_00"] = place(crop(s2, run_comps[11]["mask"]), k2)

    # parado de lado + esperando de frente
    side_pair = rows[2][3]
    sub = crop(s2, side_pair["mask"])
    col = (sub[..., 3] > 60).sum(axis=0)
    mid = sub.shape[1] // 2
    split = mid - 30 + int(np.argmin(col[mid - 30:mid + 30]))
    right = sub[:, split:]
    ys, xs = np.where(right[..., 3] > 20)
    right = right[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    legs = []
    for i, c in enumerate(run_comps[:11]):
        fr = crop(s2, c["mask"])
        low = fr[int(fr.shape[0] * 0.62):, :, 3] > 60
        cols = np.where(low.any(axis=0))[0]
        legs.append(cols.max() - cols.min())
    best = int(np.argmin(legs))
    print("idle usa run_%02d (pernas %dpx)" % (best, legs[best]))
    frames["idle_00"] = place(crop(s2, run_comps[best]["mask"]), k2)
    frames["profile_00"] = place(right, k2)
    frames["wait_00"] = place(crop(s2, front[0]["mask"]), k2)
    frames["wait_01"] = place(crop(s2, front[1]["mask"]), k2)
    frames["wait_02"] = place(crop(s2, front[4]["mask"]), k2)   # aceno
    frames["wait_03"] = place(crop(s2, front[5]["mask"]), k2)   # mão no capacete
    frames["crouch_00"] = place(crop(s2, front[6]["mask"]), k2)  # agachado (coleta)

    # pulo (sheet 1): 0 agacha (com poeira no chão), 1-3 subida sem poeira
    frames["jump_start_00"] = place(crop(s1, top[0]["mask"]), k1)
    for i, c in enumerate(top[1:4]):
        sl = c["slice"]
        sub_img = s1[sl[0], sl[1]].copy()
        keep = body_only(sub_img, dil=2)
        sub_img[..., 3] = np.where(keep, sub_img[..., 3], 0)
        ys, xs = np.where(sub_img[..., 3] > 20)
        frames[f"rise_{i:02d}"] = place(sub_img[ys.min():ys.max() + 1, xs.min():xs.max() + 1], k1)
    # aterrissagem
    for i, c in enumerate(bot[2:5]):
        frames[f"land_{i:02d}"] = place(crop(s1, c["mask"]), k1)

    for name, im in frames.items():
        im.save(os.path.join(OUT, f"astro_{name}.png"))
    manifest = {"canvas": CANVAS, "feet_y": FEET_Y, "stand_h": STAND_H, "frames": sorted(frames)}
    with open(os.path.join(os.path.dirname(__file__), "player_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=1)
    print(len(frames), "frames salvos em", os.path.abspath(OUT))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
