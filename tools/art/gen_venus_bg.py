"""Fundo em camadas de VÊNUS (estilo cartum: formas chapadas, contorno grosso, cel-shading).
Céu alaranjado denso (o Sol nunca aparece), virga, horizonte curvado para cima, vulcões, colunas de basalto.
Todas as camadas repetem sem emenda. Saída: assets/environments/venus/backgrounds/bg_*.png"""
import math, os
import numpy as np
from PIL import Image
from vec import Canvas, hexc, mix, shade, vgrad, SS
from gen_backgrounds import ridge, fill_below, W

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "backgrounds")
os.makedirs(OUT, exist_ok=True)
INK = "#1d0f14"
rng = np.random.default_rng(11)


def cloud(c, cx, cy, w, h, seed, top, bot, ink=INK, ow=4.5):
    """Nuvem cartum: círculos unidos, contorno único, luz em cima e sombra embaixo."""
    r = np.random.default_rng(seed)
    n = max(4, int(w / 70))
    parts = []
    for i in range(n):
        t = (i + 0.5) / n
        rad = h * (0.45 + 0.55 * math.sin(math.pi * t) ** 0.8) * r.uniform(0.85, 1.1)
        parts.append((cx - w / 2 + t * w, cy - (rad * 0.35 if 0 < i < n - 1 else 0), rad))
    for dx in (-W, 0, W):
        if cx + dx + w / 2 < -10 or cx + dx - w / 2 > W + 10:
            continue
        for (x, y, rad) in parts:
            c.ellipse(x + dx, y, rad + ow, rad * 0.9 + ow, ink)
        c.rect(cx + dx - w / 2 + 6, cy, cx + dx + w / 2 - 6, cy + h * 0.45 + ow, ink)
        for (x, y, rad) in parts:
            c.ellipse(x + dx, y, rad, rad * 0.9, top)
        c.rect(cx + dx - w / 2 + 8, cy, cx + dx + w / 2 - 8, cy + h * 0.45, top)
        # sombra de baixo
        c.rect(cx + dx - w / 2 + 8, cy + h * 0.1, cx + dx + w / 2 - 8, cy + h * 0.45, bot)
        for (x, y, rad) in parts:                       # brilho no alto-esquerda
            c.ellipse(x + dx - rad * 0.2, y - rad * 0.28, rad * 0.55, rad * 0.4, shade(top, 0.22))


def make_sky():
    H = 1200
    c = Canvas(W, H, edge_fade=False)
    stops = [(0.0, "#2b0e12"), (0.35, "#5a1d12"), (0.65, "#a5400f"), (0.88, "#e0701c"), (1.0, "#f59a2b")]
    g = Image.new("RGBA", c.im.size)
    for (t0, c0), (t1, c1) in zip(stops[:-1], stops[1:]):
        band = vgrad(c.im.size, c0, c1, t0 * H * SS, t1 * H * SS)
        mask = Image.new("L", c.im.size, 0)
        mask.paste(255, (0, int(t0 * H * SS), c.im.size[0], int(t1 * H * SS) + 1))
        g.paste(band, (0, 0), mask)
    c.im.alpha_composite(g)
    # mancha clara difusa onde o Sol "estaria" atrás das nuvens (nunca se vê o disco)
    for dx in (-W, 0, W):
        c.glow(1300 + dx, 640, 700, (255, 190, 90, 140), 0.8)
    # faixas de nuvens: teto escuro em cima, mais claras perto do horizonte
    for i in range(9):
        cloud(c, 120 + i * 230 + rng.uniform(-40, 40), 120 + rng.uniform(-30, 40), rng.uniform(420, 560), rng.uniform(95, 140),
              100 + i, "#4a1a14", "#2e100f")
    for i in range(8):
        cloud(c, 200 + i * 250 + rng.uniform(-50, 50), 390 + rng.uniform(-40, 40), rng.uniform(380, 520), rng.uniform(80, 120),
              200 + i, "#8a3414", "#5f2310")
    for i in range(7):
        cloud(c, 90 + i * 280 + rng.uniform(-60, 60), 640 + rng.uniform(-30, 30), rng.uniform(330, 470), rng.uniform(70, 100),
              300 + i, "#c4571b", "#9a3d14")
    img = c.result(); img.save(os.path.join(OUT, "bg_sky.png")); return img


def virga(c, x, y, length, seed):
    r = np.random.default_rng(seed)
    for k in range(r.integers(5, 9)):
        sx = x + r.uniform(-90, 90)
        L = length * r.uniform(0.55, 1.0)
        slant = 0.22
        pts = [(sx - 2.5, y), (sx + 2.5, y), (sx + 1 + slant * L, y + L), (sx - 1 + slant * L, y + L)]
        c.poly_grad(pts, (255, 214, 140, 150), (255, 214, 140, 0), y, y + L)


def make_far():
    H = 820
    c = Canvas(W, H, edge_fade=False)
    # virga embaixo das nuvens (chuva ácida que evapora antes de chegar ao chão)
    xs = [150, 520, 930, 1330, 1700]
    for i, x in enumerate(xs):
        virga(c, x, 270, 210 + 40 * (i % 2), 40 + i)
    for i, x in enumerate(xs):
        cloud(c, x, 250 + 12 * (i % 3), 460, 105, 400 + i, "#a2441a", "#76301a")
    c.rect(0, H - 160, W, H, (255, 150, 60, 0))
    img = c.result(); img.save(os.path.join(OUT, "bg_far.png")); return img


def make_horizon():
    """Estática na tela: planície de lava com o horizonte curvado PARA CIMA nas bordas (super-refração)."""
    Hh = 700
    c = Canvas(W, Hh, edge_fade=False)
    top = lambda x: 330 - 250 * ((x - W / 2) / (W / 2)) ** 2
    pts = [(x, top(x)) for x in range(0, W + 1, 16)]
    # brilho de calor sobre o horizonte
    c.glow(W / 2, top(W / 2) + 10, 1100, (255, 170, 60, 110), 0.7)
    body = pts + [(W, Hh), (0, Hh)]
    c.poly_grad(body, "#6a2a1c", "#2d1318", 80, Hh)
    c.line(pts, "#ffb347", 7)                       # faixa de lava/calor no horizonte
    c.line([(x, y + 9) for x, y in pts], INK, 5)
    r = np.random.default_rng(5)
    for _ in range(26):                              # rios de lava distantes
        x0 = r.uniform(60, W - 60)
        y0 = top(x0) + r.uniform(40, 220)
        seg = [(x0 + k * r.uniform(30, 60), y0 + r.uniform(-8, 8) + k * 6) for k in range(r.integers(3, 6))]
        c.line(seg, "#ff7a1f", 4.5); c.line(seg, "#ffd06a", 1.8)
    img = c.result(); img.save(os.path.join(OUT, "bg_horizon.png")); return img


def volcano(c, cx, base_y, w, h, seed):
    r = np.random.default_rng(seed)
    lip = h * 0.10
    left, right = cx - w / 2, cx + w / 2
    cone = [(left, base_y), (cx - w * 0.11, base_y - h), (cx + w * 0.11, base_y - h), (right, base_y)]
    c.poly(cone, INK)                                         # contorno
    inner = [(left + 6, base_y), (cx - w * 0.105, base_y - h + 4), (cx + w * 0.105, base_y - h + 4), (right - 6, base_y)]
    c.poly_grad(inner, "#6a3340", "#3a1c28", base_y - h, base_y)
    c.poly([(cx + w * 0.02, base_y - h + 6), (cx + w * 0.105, base_y - h + 4), (right - 6, base_y), (cx + w * 0.25, base_y)], (20, 8, 14, 110))
    # cratera com lava
    c.ellipse(cx, base_y - h, w * 0.115, lip, INK)
    c.ellipse(cx, base_y - h + 1, w * 0.10, lip * 0.75, "#ff8a1f")
    c.ellipse(cx, base_y - h + 3, w * 0.07, lip * 0.45, "#ffd06a")
    c.glow(cx, base_y - h, w * 0.9, (255, 140, 40, 130), 0.9)
    # rios de lava descendo
    for k in range(3):
        sx = cx + r.uniform(-w * 0.07, w * 0.07)
        pts = [(sx, base_y - h + 8)]
        x, y = sx, base_y - h + 8
        for _ in range(5):
            x += r.uniform(-18, 26) * (1 if k != 0 else -1); y += h * 0.17
            pts.append((x, y))
        c.line(pts, INK, 11); c.line(pts, "#ff7a1f", 6); c.line(pts, "#ffc454", 2.4)
    # fumaça subindo (nuvens cartum escuras)
    for j in range(4):
        cloud(c, cx + j * 18 - 20, base_y - h - 60 - j * 70, 130 - j * 10, 55 + j * 8, seed * 10 + j, "#5a3a3a", "#3a2227", ow=4)


def make_mid():
    H = 780
    c = Canvas(W, H, edge_fade=False)
    gnd = ridge(base=640, amp=26, seed=61, octaves=((2, 1.0), (3, 0.5), (6, 0.25)))
    for cx, h, w in ((330, 330, 520), (1010, 250, 420), (1590, 360, 560)):
        volcano(c, cx, 660, w, h, int(cx) % 97)
    c.poly_grad(fill_below(gnd, H), "#5a2c33", "#2c1219", 600, H)
    c.line(gnd, INK, 5)
    img = c.result(); img.save(os.path.join(OUT, "bg_mid.png")); return img


def basalt_columns(c, x, base_y, count, seed, color="#3d2230", dark="#2a1520"):
    r = np.random.default_rng(seed)
    cx = x
    for i in range(count):
        w = r.uniform(46, 70)
        h = r.uniform(90, 250)
        top_y = base_y - h
        tilt = r.uniform(-8, 8)
        col = [(cx, base_y), (cx + tilt, top_y + 12), (cx + w * 0.5 + tilt, top_y), (cx + w + tilt, top_y + 12), (cx + w, base_y)]
        c.poly(col, INK)
        c.poly([(cx + 4, base_y), (cx + tilt + 4, top_y + 15), (cx + w * 0.5 + tilt, top_y + 5), (cx + w + tilt - 4, top_y + 15), (cx + w - 4, base_y)], color)
        c.poly([(cx + w * 0.5 + tilt, top_y + 5), (cx + w + tilt - 4, top_y + 15), (cx + w - 4, base_y), (cx + w * 0.55, base_y)], dark)
        c.line([(cx + w * 0.3, top_y + 40), (cx + w * 0.35, top_y + 70), (cx + w * 0.28, top_y + 100)], "#ff7a1f", 3)   # rachadura de lava
        cx += w * r.uniform(0.7, 0.95)
    return cx


def make_near():
    H = 640
    c = Canvas(W, H, edge_fade=False)
    pts = ridge(base=380, amp=70, seed=71, octaves=((1, 1.0), (3, 0.55), (6, 0.3), (10, 0.12)))
    c.poly_grad(fill_below(pts, H), "#3a1f2a", "#1c0d14", 260, H)
    c.line(pts, INK, 5)
    for x, n, sd in ((60, 4, 1), (620, 5, 2), (1240, 4, 3), (1700, 3, 4)):
        base = min(pts, key=lambda p: abs(p[0] - x))[1] + 16
        basalt_columns(c, x, base, n, sd)
    img = c.result(); img.save(os.path.join(OUT, "bg_near.png")); return img


def make_fore():
    H = 210
    c = Canvas(W, H, edge_fade=False)
    pts = ridge(base=150, amp=45, seed=83, octaves=((2, 1.0), (4, 0.6), (7, 0.4), (12, 0.2)))
    c.poly(fill_below(pts, H), "#120709")
    c.line(pts, "#4a1f1a", 3)
    r = np.random.default_rng(9)
    for cx in (150, 520, 880, 1290, 1640):
        yy = min(pts, key=lambda p: abs(p[0] - cx))[1] + 8
        for dx, hh in ((-26, r.uniform(34, 56)), (0, r.uniform(56, 90)), (28, r.uniform(30, 48))):
            x = cx + dx
            c.poly([(x - 18, yy), (x - 3, yy - hh), (x + 18, yy)], "#190b0e")
            c.line([(x - 3, yy - hh), (x + 18, yy)], (255, 120, 40, 170), 3)
    for _ in range(40):                              # brasas
        x, y = r.uniform(0, W), r.uniform(20, 150)
        c.ellipse(x, y, 2.2, 2.2, (255, 150, 50, 200))
    img = c.result(); img.save(os.path.join(OUT, "bg_fore.png")); return img


if __name__ == "__main__":
    sky, far, hor, mid, near, fore = make_sky(), make_far(), make_horizon(), make_mid(), make_near(), make_fore()
    prev = Image.new("RGBA", (W, 1080), (0, 0, 0, 255))
    prev.alpha_composite(sky.crop((0, 120, W, 1200)), (0, 0))
    for im, y in ((far, 260), (hor, 380), (mid, 320), (near, 470), (fore, 870)):
        prev.alpha_composite(im, (0, y))
    prev.save("/home/claude/work/preview_bg_venus.png")
    print("venus bg ok")
