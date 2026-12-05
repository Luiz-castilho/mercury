"""Recorta a arte da barra de vida do chefe e o letreiro (Pr0gr4m-revive) nas peças que o Godot usa.

Uso:  python tools/art/slice_boss_bar.py <barra.png> <letreiro.png> [pasta_saida]
      (pasta padrão: assets/ui/boss/program)

Entrada: as artes originais (PNG com fundo transparente, 2172x724): a barra cheia com as 2 baterias acesas e o letreiro.
Saída (barra reduzida para 1000 px de largura, letreiro para 1100 px):
  boss_bar_frame.png      moldura com o canal de vida escuro e as baterias apagadas
  boss_bar_fill.png       só o canal de vida aceso (vira o TextureProgressBar)
  boss_bar_battery_1.png  bateria da esquerda acesa
  boss_bar_battery_2.png  bateria da direita acesa
  boss_title.png          letreiro de apresentação
e imprime as posições (x, y, largura, altura) de cada peça dentro de uma área de 1000x333,
que são as usadas em ui/boss_bar/program_boss_bar.tscn. Se trocar a arte e as posições mudarem, atualize a cena.
Requer: pip install pillow numpy scipy
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

BAR_WIDTH = 1000
TITLE_WIDTH = 1100
REF_W, REF_H = 2172, 724          # tamanho da arte original; as faixas abaixo são medidas nela


def _y(h, v):
    return round(h * v / REF_H)


def _x(w, v):
    return round(w * v / REF_W)


def channel_mask(px):
    r, g, b, a = (px[..., i] for i in range(4))
    cand = (b - r > 20) & (a > 200)
    h, w = cand.shape
    band = np.zeros_like(cand)
    band[_y(h, 318):_y(h, 450), _x(w, 115):_x(w, 1895)] = True   # faixa do canal de vida
    lab, _ = nd.label(cand & band)
    seed = lab[_y(h, 390), _x(w, 1000)]
    m = nd.binary_fill_holes(lab == seed)              # inclui os raios brancos dentro do canal
    m[_y(h, 444):, :] = False
    return m


def battery_masks(px):
    r, g, b = px[..., 0], px[..., 1], px[..., 2]
    h, w = r.shape
    box = np.zeros(r.shape, bool)
    box[_y(h, 330):_y(h, 452), _x(w, 1900):_x(w, 2075)] = True
    cyan = (g > 150) & (b > 150) & (r < 120) & box
    lab, n = nd.label(cyan)
    sizes = nd.sum(cyan, lab, range(1, n + 1))
    comps = [nd.binary_dilation(lab == (i + 1), iterations=2) & box for i in np.argsort(sizes)[::-1][:2]]
    comps.sort(key=lambda c: np.nonzero(c)[1].mean())
    return comps


def main():
    bar_path, title_path = sys.argv[1], sys.argv[2]
    out = sys.argv[3] if len(sys.argv) > 3 else "assets/ui/boss/program"
    os.makedirs(out, exist_ok=True)
    src = Image.open(bar_path).convert("RGBA")
    px = np.array(src).astype(float)
    m = channel_mask(px)
    bats = battery_masks(px)
    s = BAR_WIDTH / src.width
    size = (round(src.width * s), round(src.height * s))

    def save(arr, name):
        im = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)
        a = np.array(im)
        ys, xs = np.nonzero(a[..., 3] > 8)
        box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        im.crop(box).save(os.path.join(out, name))
        print(f"{name}: x={box[0]} y={box[1]} w={box[2] - box[0]} h={box[3] - box[1]}")

    def only(mask):
        arr = np.zeros_like(px)
        arr[mask] = px[mask]
        return arr

    save(only(m), "boss_bar_fill.png")
    frame = px.copy()
    ch = frame[m][:, :3]
    frame[m, :3] = ch * 0.18 + ch.mean(axis=1, keepdims=True) * 0.10 + np.array([4, 8, 16])
    for c in bats:
        p = frame[c][:, :3]
        frame[c, :3] = p.mean(axis=1, keepdims=True) * 0.15 + np.array([18, 30, 38])
    save(frame, "boss_bar_frame.png")
    for i, c in enumerate(bats):
        save(only(c), f"boss_bar_battery_{i + 1}.png")

    title = Image.open(title_path).convert("RGBA")
    ts = TITLE_WIDTH / title.width
    title = title.resize((round(title.width * ts), round(title.height * ts)), Image.LANCZOS)
    a = np.array(title)
    ys, xs = np.nonzero(a[..., 3] > 8)
    title.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)).save(os.path.join(out, "boss_title.png"))
    print("boss_title.png salvo")


if __name__ == "__main__":
    main()
