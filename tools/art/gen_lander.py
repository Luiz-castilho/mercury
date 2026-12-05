"""Nave pousada de Vênus a partir da arte enviada (Nave_espacial_futurista_com_propulsores_azuis.png):
recorte do fundo branco, giro para apoiar na asa e na barbatana, correção de cor quente (luz do céu alaranjado em cima,
reflexo do solo embaixo), fuligem, contorno igual ao dos outros props, sombra de contato e poeira nos pontos de apoio.
Uso: python tools/art/gen_lander.py <nave.png>   ->  assets/environments/venus/props/lander.png"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "props", "lander.png")
INK = (42, 16, 14)
W_FINAL = 760


def cutout(path):
    """A arte enviada já tem fundo transparente: usa o canal alfa (e só limpa a franja)."""
    im = Image.open(path).convert("RGBA")
    arr = np.array(im)
    al = arr[..., 3].astype(float) / 255.0
    al = np.clip((al - 0.35) * 1.8, 0, 1)
    arr[..., 3] = (al * 255).astype(np.uint8)
    im = Image.fromarray(arr, "RGBA")
    ys, xs = np.where(arr[..., 3] > 20)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def grade(im):
    """Integra a cor: topo recebe luz laranja do céu, a barriga reflete o solo ferrugem; um pouco de poeira/fuligem."""
    a = np.array(im).astype(float)
    h, w = a.shape[:2]
    rgb, al = a[..., :3], a[..., 3] / 255.0
    ys = (np.arange(h)[:, None] / h) * np.ones((1, w))
    xs = (np.arange(w)[None, :] / w) * np.ones((h, 1))
    blue = (rgb[..., 2] > rgb[..., 0] + 40) & (rgb[..., 2] > 120)       # propulsores: mantém o azul como detalhe
    warm = np.array([1.00, 0.84, 0.66])
    shade = 1.04 - 0.34 * ys                                             # mais claro em cima, mais escuro embaixo
    tint = rgb * warm[None, None, :] * shade[..., None]
    # reflexo do solo (barriga): tom ferrugem
    refl = np.clip((ys - 0.62) / 0.38, 0, 1)[..., None]
    tint = tint * (1 - 0.35 * refl) + np.array([150, 70, 40]) * 0.35 * refl * (tint.mean(-1, keepdims=True) / 200.0)
    # luz de contorno quente no alto/direita (sol escondido nas nuvens)
    rim = np.clip(1.0 - ys * 1.6, 0, 1) * np.clip(xs * 1.2, 0, 1) * 0.16
    tint = tint + np.array([255, 190, 110]) * rim[..., None]
    # fuligem/poeira: manchas escuras e ocres perto do chão
    rng = np.random.default_rng(3)
    noise = ndi.gaussian_filter(rng.normal(0, 1, (h, w)), 9)
    noise = (noise - noise.min()) / (np.ptp(noise) + 1e-6)
    dirt = np.clip((ys - 0.55) * 2.2, 0, 1) * np.clip(noise * 1.4 - 0.35, 0, 1) * 0.55
    tint = tint * (1 - dirt[..., None]) + np.array([120, 74, 44]) * dirt[..., None]
    out = np.where(blue[..., None], rgb * 0.92 + np.array([20, 10, 0]), tint)
    return Image.fromarray(np.dstack([np.clip(out, 0, 255), a[..., 3]]).astype(np.uint8), "RGBA")


def outline(im, r=2):
    a = np.array(im)
    solid = a[..., 3] > 160
    ring = ndi.binary_dilation(solid, structure=ndi.generate_binary_structure(2, 2), iterations=r)
    base = np.zeros_like(a)
    base[ring] = (*INK, 255)
    base = Image.fromarray(base, "RGBA")
    base.alpha_composite(im)
    return base


def puff(draw, cx, cy, r):
    draw.ellipse((cx - r - 3, cy - r - 3, cx + r + 3, cy + r + 3), fill=INK + (255,))
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(222, 160, 100, 255))
    draw.ellipse((cx - r * 0.7, cy - r * 0.8, cx + r * 0.2, cy - r * 0.05), fill=(244, 196, 134, 255))


def main(src):
    ship = cutout(src)
    ship = ship.rotate(-16.5, resample=Image.BICUBIC, expand=True)          # asa e barbatana ficam no mesmo nível
    ys, xs = np.where(np.array(ship)[..., 3] > 20)
    ship = ship.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    ship = ship.resize((W_FINAL, round(ship.height * W_FINAL / ship.width)), Image.LANCZOS)
    ship = outline(grade(ship), 2)
    w, h = ship.size
    pad = 14
    cv = Image.new("RGBA", (w + 60, h + pad + 30), (0, 0, 0, 0))
    sa = np.array(ship)[..., 3]
    bottom = h - 1
    # pontos de apoio: parte mais baixa à esquerda (ponta da asa) e à direita (barbatana)
    colmax = np.array([np.where(sa[:, x] > 160)[0].max() if (sa[:, x] > 160).any() else 0 for x in range(w)])
    left = int(np.argmax(colmax[: w // 2]))
    right = w // 2 + int(np.argmax(colmax[w // 2:]))
    # sombra de contato (atrás da nave)
    shadow = Image.new("RGBA", cv.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(shadow)
    gy = 30 + h + pad - 18
    d.ellipse((30 + w * 0.06, gy - 12, 30 + w * 0.94, gy + 16), fill=(52, 18, 10, 120))
    shadow = shadow.filter(ImageFilter.GaussianBlur(9))
    cv.alpha_composite(shadow)
    cv.alpha_composite(ship, (30, 30 + pad - 18 + (colmax.max() - bottom) * 0))
    # poeira nos apoios (por cima, no estilo cartum dos outros props)
    puffs = Image.new("RGBA", cv.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(puffs)
    for px, py in ((30 + left, 30 + pad - 18 + colmax[left]), (30 + right, 30 + pad - 18 + colmax[right])):
        for dx, dy, r in ((-30, 4, 13), (-12, 8, 17), (14, 6, 15), (34, 8, 11)):
            puff(pd, px + dx, py + dy - 6, r)
    cv.alpha_composite(puffs)
    ys, xs = np.where(np.array(cv)[..., 3] > 6)
    cv = cv.crop((max(xs.min() - 2, 0), max(ys.min() - 2, 0), xs.max() + 3, ys.max() + 3))
    cv.save(OUT)
    print("lander", cv.size)


if __name__ == "__main__":
    main(sys.argv[1])
