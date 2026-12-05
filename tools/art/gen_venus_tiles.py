"""Tiles de VÊNUS (cartum): basalto, enxofre/poeira, rocha de magma, placas de carbeto + ouro; plataformas; lava.
Reaproveita o atlas e o TileSet de gen_tiles.py (mesmas coordenadas), trocando paleta e desenhos."""
import math
import numpy as np
import gen_tiles as g
from vec import Canvas, hexc, mix, shade

T = g.T
INK = "#2a100e"

g.PAL = {
    "rock":    dict(base="#6a2c26", dark="#4d1f1c", light="#8a3c30", line=INK, cap="#e0702a", cap_dark="#b9531f", cap_hi="#ffa24a", glow="#ffb12a", R=12),
    "dust":    dict(base="#d98a36", dark="#b9702a", light="#f2b24f", line="#6b2e18", cap="#f5c25e", cap_dark="#d98a36", cap_hi="#ffe39a", glow="#ffe39a", R=22),
    "crystal": dict(base="#5b2622", dark="#431a18", light="#7a3830", line=INK, cap="#d9602a", cap_dark="#a8461e", cap_hi="#ffc15a", glow="#ffa21a", R=12),
    "metal":   dict(base="#5a2f2c", dark="#3e1f1e", light="#7a423a", line="#240d0c", cap="#7a423a", cap_dark="#4e2824", cap_hi="#b0695a", glow="#ff9a2e", R=6),
}

_outline = g.outline
g.outline = lambda c, e, r, R, color, w: _outline(c, e, r, R, color, w * 1.45)   # contorno mais grosso = mais cartum


def crack(c, x, y, rng, glow=True):
    pts = [(x, y)]
    for _ in range(rng.integers(2, 4)):
        x += rng.uniform(4, 9); y += rng.uniform(-6, 7)
        pts.append((x, y))
    if glow:
        c.line(pts, (255, 120, 30, 90), 5)
    c.line(pts, "#ff8a1f", 2.4)
    c.line(pts, "#ffd27a", 1.0)


def details(c, mat, variant, rng):
    p = g.PAL[mat]
    if mat in ("rock", "dust"):                          # facetas angulares, como nas rochas desenhadas
        for _ in range(2 + variant % 2):
            x, y = rng.uniform(12, 40), rng.uniform(24, 46)
            w, h = rng.uniform(10, 18), rng.uniform(8, 14)
            pts = [(x, y + h * 0.4), (x + w * 0.3, y), (x + w, y + h * 0.2), (x + w * 0.9, y + h), (x + w * 0.1, y + h)]
            c.poly(pts, shade(p["base"], 0.14 if mat == "rock" else -0.1))
            c.line(pts + [pts[0]], shade(p["base"], -0.5), 1.6)
        if mat == "dust":
            for _ in range(4):
                c.ellipse(rng.uniform(10, 54), rng.uniform(22, 54), 1.6, 1.6, shade(p["base"], 0.3))
        elif variant == 2:
            crack(c, rng.uniform(14, 34), rng.uniform(30, 48), rng)
    elif mat == "crystal":                               # cristais laranja brilhando na rocha
        for _ in range(2 + variant % 2):
            x, y = rng.uniform(16, 48), rng.uniform(30, 52)
            h = rng.uniform(11, 18); w = rng.uniform(3.5, 5.5)
            c.glow(x, y - h * 0.4, 18, (255, 160, 30, 120), 0.7)
            c.poly([(x - w, y), (x - 1, y - h), (x + w, y)], "#ff9a1f")
            c.poly([(x - 1, y - h), (x + w, y), (x + 0.5, y)], "#e0600f")
            c.poly([(x - w, y), (x - 1, y - h), (x - w * 0.2, y - h * 0.4)], "#ffd27a")
            c.line([(x - w, y), (x - 1, y - h), (x + w, y)], INK, 1.3)
    else:                                                # painéis tech com faixa luminosa laranja
        strip = "#ff9a2e"
        if variant == 0:
            c.glow(32, 32, 24, (255, 150, 40, 90), 0.7); c.rect(14, 30, 50, 34, strip, 2)
        elif variant == 1:
            c.glow(32, 36, 24, (255, 150, 40, 90), 0.7); c.rect(30, 16, 34, 52, strip, 2)
        elif variant == 2:
            c.line([(14, 16), (50, 52)], shade(p["base"], -0.5), 3); c.line([(50, 16), (14, 52)], shade(p["base"], -0.5), 3)
            c.rect(14, 46, 50, 49, strip, 1)
        else:
            c.glow(32, 36, 24, (255, 150, 40, 90), 0.7)
            c.rect(14, 26, 30, 29, strip, 1); c.rect(34, 26, 50, 29, strip, 1); c.rect(14, 44, 50, 47, strip, 1)
g.details = details


def platform_tile(kind, has_l, has_r, seed=0):
    rng = np.random.default_rng(seed + 31)
    c = Canvas(T, T)
    x0, x1 = (0 if has_l else 4), (T if has_r else T - 4)
    ends = not (has_l and has_r)
    if kind == "rock":
        base = "#6a2c26"
        c.rect(x0 - 2, -2, x1 + 2, 24, INK, r=8 if ends else 0)
        c.rect(x0, 0, x1, 20, base, r=7 if ends else 0)
        c.rect(x0, 0, x1, 8, "#e0702a", r=3 if ends else 0)
        c.rect(x0, 0, x1, 3, "#ffa24a")
        c.rect(x0, 13, x1, 20, shade(base, -0.3))
        for cx in ((14, 46) if ends else (16, 48)):
            c.poly([(cx - 8, 20), (cx + 8, 20), (cx + rng.uniform(-3, 3), 33)], INK)
            c.poly([(cx - 5, 20), (cx + 5, 20), (cx, 29)], shade(base, -0.15))
        crack(c, 24, 14, rng, glow=False)
    elif kind == "crystal":                              # cristal de enxofre
        c.glow(32, 12, 40, (255, 220, 90, 90), 0.8)
        pts = [(x0, 1), (x1, 1), (x1 - (4 if not has_r else 0), 19), (x0 + (4 if not has_l else 0), 19)]
        c.poly([(px + (-2 if px == x0 else 2 if px == x1 else 0), py + (-2 if py < 5 else 2)) for px, py in pts], INK)
        c.poly_grad(pts, "#ffc15a", "#e0701a", 1, 19)
        for i in range(-1, 5):
            c.line([(6 + i * 16, 1), (14 + i * 16, 19)], (255, 255, 255, 140), 1.6)
        for cx in ((12, 50) if ends else (20, 44)):
            c.poly([(cx - 6, 19), (cx + 6, 19), (cx, 32)], INK)
            c.poly([(cx - 4, 19), (cx + 4, 19), (cx, 28)], "#f0b82a")
    else:                                                # passarela de ouro/carbeto
        c.rect(x0 - 2, -2, x1 + 2, 16, INK, r=3)
        c.rect(x0, 0, x1, 12, "#6a3a34", r=2)
        c.rect(x0, 0, x1, 4, "#e0b04a")
        for i in range(0, T, 8):
            c.rect(i + 1, 6, i + 4, 11, shade("#6a3a34", -0.45), 1)
        c.rect(x0, 10, x1, 13, "#3e1f1e")
        for cx in ((10, 54) if ends else (32,)):
            c.poly([(cx - 4, 13), (cx + 4, 13), (cx + 2, 31), (cx - 2, 31)], INK)
            c.poly([(cx - 2.5, 13), (cx + 2.5, 13), (cx + 1, 29), (cx - 1, 29)], "#9a5a4c")
        if not has_l:
            c.poly([(x0, 0), (x0 + 9, 0), (x0 + 5, 12), (x0, 12)], "#ff9a2e")
        if not has_r:
            c.poly([(x1 - 9, 0), (x1, 0), (x1, 12), (x1 - 5, 12)], "#ff9a2e")
    return c.result()
g.platform_tile = platform_tile


def spike_tile(variant, ceiling=False):
    """Chão: poça de lava borbulhando com línguas de fogo. Teto: estalactites de obsidiana pingando lava."""
    rng = np.random.default_rng(700 + variant + (40 if ceiling else 0))
    c = Canvas(T, T)
    if not ceiling:
        top = 34
        pts = [(x, top + 3 * math.sin(2 * math.pi * x / 32 + variant)) for x in range(0, T + 1, 2)]
        c.glow(32, 40, 60, (255, 120, 30, 120), 0.9)
        body = pts + [(T, T), (0, T)]
        c.poly(body, INK)
        c.poly_grad([(x, y + 3) for x, y in pts] + [(T, T), (0, T)], "#ff9a2e", "#d4400f", top, T)
        c.line([(x, y + 3) for x, y in pts], "#ffe08a", 3)
        for i in range(3 + variant):                        # línguas de fogo
            cx = (i + 0.5) * T / (3 + variant) + rng.uniform(-3, 3)
            h = rng.uniform(16, 30)
            w = rng.uniform(6, 9)
            fl = [(cx - w, top + 4), (cx - w * 0.3, top - h * 0.5), (cx + rng.uniform(-3, 3), top - h), (cx + w * 0.4, top - h * 0.4), (cx + w, top + 4)]
            c.poly([(x + (-2 if x < cx else 2), y + (-2 if y < top else 0)) for x, y in fl], INK)
            c.poly(fl, "#ff8a1f")
            c.poly([(cx - w * 0.5, top + 4), (cx, top - h * 0.55), (cx + w * 0.5, top + 4)], "#ffd06a")
        for _ in range(3):                                  # bolhas
            c.ellipse(rng.uniform(8, 56), rng.uniform(44, 58), rng.uniform(2, 3.5), rng.uniform(2, 3.5), "#ffd27a")
    else:
        n = 3 + variant % 2
        for i in range(n):
            cx = (i + 0.5) * T / n + rng.uniform(-3, 3)
            h = rng.uniform(26, 50) if i % 2 == 0 else rng.uniform(16, 32)
            w = rng.uniform(8, 11)
            c.poly([(cx - w - 2, 0), (cx, h + 3), (cx + w + 2, 0)], INK)
            c.poly([(cx - w, 0), (cx, h), (cx + w, 0)], "#5c231f")
            c.poly([(cx + w, 0), (cx, h), (cx + 1, 0)], "#3e1514")
            c.line([(cx - w * 0.5, 2), (cx - 1, h - 6)], "#8a5a78", 1.6)
            c.ellipse(cx, h + 5, 2.6, 3.4, "#ff8a1f")
            c.glow(cx, h + 5, 18, (255, 120, 30, 130), 0.8)
    return c.result()
g.spike_tile = spike_tile

if __name__ == "__main__":
    g.build()
    print("tiles de vênus ok")
