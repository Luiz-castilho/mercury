"""Props soltos de Vênus (rochas, cristais, estruturas, coletável, farol). Estilo vetorial com contorno escuro.
Saída: assets/environments/venus/props/*.png  (âncora: base-centro; os 'stalactite_*' ancoram no topo)
"""
import math, os
import numpy as np
from vec import Canvas, hexc, mix, shade

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "props")
os.makedirs(OUT, exist_ok=True)
LINE = "#1d1520"


def save(c, name):
    c.result().save(os.path.join(OUT, name + ".png"))


def thick(c, pts, w, col, line=LINE, ow=2.0):
    c.line(pts, line, w + ow * 2)
    c.line(pts, col, w)


def rock(name, w, h, seed, base="#5a4b53"):
    rng = np.random.default_rng(seed)
    c = Canvas(w, h)
    n = 9
    pts = [(4, h - 3)]
    for i in range(1, n):
        t = i / n
        x = 4 + t * (w - 8)
        top = h * (0.12 + 0.55 * abs(math.sin(math.pi * t)) ** 0.5 * 0.0)
        y = h - (h - 8) * (math.sin(math.pi * t) ** 0.7) * rng.uniform(0.82, 1.0)
        pts.append((x, y))
    pts.append((w - 4, h - 3))
    c.poly_grad(pts, shade(base, 0.12), shade(base, -0.28), 0, h)
    # facetas
    mid = (w / 2 + rng.uniform(-8, 8), h * 0.45)
    c.poly([pts[2], pts[3], mid], shade(base, 0.25))
    c.poly([pts[-3], pts[-2], (w - 4, h - 3), mid], shade(base, -0.35))
    c.poly([pts[1], pts[2], mid, (4, h - 3)], shade(base, -0.12))
    # poeira em cima
    top_pts = [p for p in pts[1:-1]]
    c.line(top_pts, "#dcc7ad", 3.2)
    c.line(pts + [pts[0]], LINE, 2.4)
    save(c, name)


def gem(c, cx, by, h, w, col, tilt=0.0, outline=LINE):
    tip = (cx + tilt, by - h)
    c.glow(cx + tilt * 0.4, by - h * 0.5, max(h, 40) * 0.9, hexc(col, 100), 0.7)
    c.poly([(cx - w, by), tip, (cx + w, by)], col)
    c.poly([tip, (cx + w, by), (cx + w * 0.15, by)], shade(col, -0.3))
    c.poly([(cx - w, by), tip, (cx - w * 0.2, by - h * 0.35)], shade(col, 0.45))
    c.line([(cx - w, by), tip, (cx + w, by)], outline, 2.0)


def crystal_cluster(name, w, h, col1, col2, seed):
    rng = np.random.default_rng(seed)
    c = Canvas(w, h)
    # base de rocha
    c.poly([(4, h - 2), (w * 0.2, h - 22), (w * 0.8, h - 24), (w - 4, h - 2)], "#4a3d47", LINE, 2.2)
    c.poly([(w * 0.2, h - 22), (w * 0.5, h - 28), (w * 0.8, h - 24), (w * 0.7, h - 17), (w * 0.3, h - 16)], "#7b6773")
    specs = [(0.18, 0.55, 0.10, -6, col2), (0.38, 0.78, 0.13, -3, col1), (0.58, 1.0, 0.15, 2, col1),
             (0.78, 0.62, 0.11, 6, col2), (0.48, 0.5, 0.09, 12, col2)]
    for fx, fh, fw, tilt, col in sorted(specs, key=lambda s: s[1]):
        gem(c, w * fx + 6, h - 14, (h - 26) * fh * rng.uniform(0.92, 1.05), w * fw, col, tilt)
    save(c, name)


def lamp_post():
    c = Canvas(64, 190)
    c.glow(32, 28, 150, (255, 200, 120, 190), 0.9)
    thick(c, [(32, 188), (32, 36)], 6, "#6f7c8b")
    c.poly([(18, 188), (46, 188), (40, 176), (24, 176)], "#4b5663", LINE, 2)
    c.poly([(16, 30), (48, 30), (42, 12), (22, 12)], "#5b6877", LINE, 2.2)
    c.rect(20, 30, 44, 38, "#fff0c4", 3)
    c.ellipse(32, 32, 14, 5, "#ffe39a")
    save(c, "lamp_post")


def antenna_mast():
    w, h = 150, 320
    c = Canvas(w, h)
    cx = 75
    thick(c, [(cx - 34, h - 2), (cx - 3, 70)], 6, "#7f8c9b")
    thick(c, [(cx + 34, h - 2), (cx + 3, 70)], 6, "#7f8c9b")
    for i, y in enumerate(range(h - 30, 90, -42)):
        t = (y - 70) / (h - 72)
        hw = 3 + 31 * t
        c.line([(cx - hw, y), (cx + hw, y)], "#5b6877", 3)
        c.line([(cx - hw, y), (cx + hw * 0.7, y - 40)], "#5b6877", 2)
    thick(c, [(cx, 74), (cx, 20)], 5, "#9aa8b8")
    # prato
    c.poly([(cx - 40, 48), (cx + 8, 58), (cx + 40, 30), (cx - 6, 18)], "#c9d3de", LINE, 2.4)
    c.poly([(cx - 40, 48), (cx - 6, 18), (cx - 6, 30), (cx - 30, 52)], "#8f9cab")
    c.line([(cx + 4, 38), (cx + 30, 70)], LINE, 5)
    c.glow(cx, 14, 50, (255, 80, 70, 200), 0.9)
    c.ellipse(cx, 14, 5, 5, "#ff6a5a", LINE, 1.6)
    save(c, "antenna_mast")


def solar_panel():
    w, h = 220, 150
    c = Canvas(w, h)
    thick(c, [(w / 2, h - 2), (w / 2, 70)], 8, "#7f8c9b")
    c.poly([(w / 2 - 28, h - 2), (w / 2 + 28, h - 2), (w / 2 + 12, h - 16), (w / 2 - 12, h - 16)], "#4b5663", LINE, 2)
    p = [(14, 80), (150, 56), (206, 18), (70, 42)]
    c.poly(p, "#1f3a6b", LINE, 2.6)
    for i in range(1, 6):   # células
        t = i / 6
        c.line([(14 + 56 * t, 80 - 38 * t), (150 + 56 * t, 56 - 38 * t)], "#4e86d6", 1.4)
    for i in range(1, 4):
        t = i / 4
        c.line([(14 + 136 * t, 80 - 24 * t), (70 + 136 * t, 42 - 24 * t)], "#4e86d6", 1.4)
    c.poly([(14, 80), (150, 56), (150, 62), (14, 88)], "#2b2f3a")
    c.poly([(110, 66), (150, 58), (190, 28), (130, 40)], (255, 255, 255, 38))
    save(c, "solar_panel")


def crate(name, w, h, seed):
    c = Canvas(w, h)
    c.rect(2, 2, w - 2, h - 2, "#6a7684", r=4)
    c.rect(2, 2, w - 2, 9, "#a8b5c4", r=3)
    c.rect(6, 12, w - 6, h - 6, "#586473", r=2)
    c.line([(8, 14), (w - 8, h - 8)], "#454f5b", 3)
    c.line([(w - 8, 14), (8, h - 8)], "#454f5b", 3)
    for (x, y) in ((8, 8), (w - 8, 8), (8, h - 8), (w - 8, h - 8)):
        c.ellipse(x, y, 2.2, 2.2, "#2c333c")
    c.rect(2, h - 14, w - 2, h - 2, (0, 0, 0, 55), r=2)
    c.line([(2, 2), (w - 2, 2), (w - 2, h - 2), (2, h - 2), (2, 2)], LINE, 2.4)
    if seed:
        c.poly([(w * 0.55, h * 0.45), (w * 0.8, h * 0.45), (w * 0.8, h * 0.62), (w * 0.55, h * 0.62)], "#e0a02e")
    save(c, name)


def radar_dish():
    w, h = 190, 150
    c = Canvas(w, h)
    thick(c, [(w / 2, h - 2), (w / 2, 84)], 10, "#6f7c8b")
    c.poly([(w / 2 - 36, h - 2), (w / 2 + 36, h - 2), (w / 2 + 18, h - 22), (w / 2 - 18, h - 22)], "#4b5663", LINE, 2.2)
    n = 30
    pts = [(w / 2 + 70 * math.cos(math.radians(200 + 140 * i / n)), 66 + 30 * math.sin(math.radians(200 + 140 * i / n)) - 20) for i in range(n + 1)]
    c.poly(pts + [(w / 2 + 70 * math.cos(math.radians(340)), 62), (w / 2 - 66, 62)], "#d8e0ea", LINE, 2.6)
    inner = [(w / 2 + 56 * math.cos(math.radians(200 + 140 * i / n)), 62 + 20 * math.sin(math.radians(200 + 140 * i / n)) - 14) for i in range(n + 1)]
    c.poly(inner, "#9aa8b8")
    thick(c, [(w / 2, 60), (w / 2 + 24, 18)], 4, "#9aa8b8")
    c.ellipse(w / 2 + 25, 16, 6, 6, "#ffb347", LINE, 1.6)
    save(c, "radar_dish")


def hab_dome():
    w, h = 320, 200
    c = Canvas(w, h)
    n = 40
    dome = [(20 + (w - 40) * i / n, h - 16 - 150 * math.sin(math.pi * i / n) ** 0.85) for i in range(n + 1)]
    c.poly_grad(dome + [(w - 20, h - 16), (20, h - 16)], "#aab6c4", "#5b6877", 40, h)
    c.poly([dome[i] for i in range(24, 41)] + [(w - 20, h - 16), (w * 0.62, h - 16)], (0, 0, 0, 46))
    for k in range(1, 5):   # nervuras
        c.line([(20 + (w - 40) * k / 5, h - 16), (20 + (w - 40) * k / 5 + (k - 2.5) * -6, 50 + abs(k - 2.5) * 22)], "#4b5663", 2.2)
    # janelas acesas
    for (x, y) in ((92, 96), (160, 80), (228, 96)):
        c.glow(x, y, 54, (255, 200, 110, 150), 0.8)
        c.rect(x - 16, y - 12, x + 16, y + 12, "#ffdd99", 6)
        c.rect(x - 16, y - 12, x + 16, y - 2, "#fff4cf", 6)
        c.line([(x, y - 12), (x, y + 12)], "#8a6a3a", 2)
    # porta
    c.rect(w / 2 - 20, h - 62, w / 2 + 20, h - 16, "#3b4450", 5)
    c.rect(w / 2 - 14, h - 56, w / 2 + 14, h - 18, "#1b2028", 3)
    # base e contorno
    c.rect(8, h - 20, w - 8, h - 6, "#4b5663", r=3)
    c.line(dome + [dome[0]], LINE, 2.8)
    c.rect(8, h - 20, w - 8, h - 19, LINE)
    save(c, "hab_dome")


def pipe():
    w, h = 170, 56
    c = Canvas(w, h)
    for x in (30, 140):
        c.poly([(x - 8, h - 2), (x + 8, h - 2), (x + 5, 30), (x - 5, 30)], "#4b5663", LINE, 2)
    c.rect(2, 8, w - 2, 34, "#7b8999", r=10)
    c.rect(2, 8, w - 2, 16, "#b7c3d1", r=8)
    c.rect(2, 26, w - 2, 34, (0, 0, 0, 55), r=6)
    for x in (22, 85, 148):
        c.rect(x - 6, 5, x + 6, 37, "#5b6877", r=3)
    c.line([(2, 8), (w - 2, 8)], LINE, 2.2)
    c.line([(2, 34), (w - 2, 34)], LINE, 2.2)
    save(c, "pipe")


def rover_wreck():
    w, h = 240, 120
    c = Canvas(w, h)
    c.poly([(30, 78), (210, 78), (200, 40), (150, 30), (110, 30), (90, 46), (40, 46)], "#c9d2dc", LINE, 2.6)
    c.poly([(110, 30), (150, 30), (160, 46), (100, 46)], "#27384f")
    c.poly([(116, 34), (146, 34), (153, 44), (108, 44)], "#4d7ab3")
    c.rect(30, 66, 212, 80, "#e0a02e")
    c.poly([(30, 78), (210, 78), (210, 82), (30, 82)], "#3d4752")
    for x in (62, 190):
        c.ellipse(x, 96, 22, 22, "#2a303a", LINE, 2.6)
        c.ellipse(x, 96, 11, 11, "#6f7c8b", LINE, 1.8)
    c.ellipse(120, 100, 16, 16, "#2a303a", LINE, 2.4)
    thick(c, [(170, 34), (186, 4), (204, 12)], 3, "#9aa8b8", ow=1.4)
    c.glow(0, 0, 1, (0, 0, 0, 0), 0)
    save(c, "rover_wreck")


def sign_arrow():
    w, h = 80, 120
    c = Canvas(w, h)
    thick(c, [(40, h - 2), (40, 30)], 6, "#6f7c8b")
    c.poly([(8, 22), (48, 22), (70, 38), (48, 54), (8, 54)], "#e0a02e", LINE, 2.4)
    c.poly([(16, 32), (44, 32), (52, 38), (44, 44), (16, 44)], "#3b2a10")
    save(c, "sign_arrow")


def lander():
    w, h = 360, 250
    c = Canvas(w, h)
    # pernas
    for sx, ex, fx in ((90, 40, 24), (270, 320, 336), (150, 130, 124), (210, 230, 236)):
        thick(c, [(sx, 150), (ex, h - 14)], 7, "#8e9bab")
        c.ellipse(fx if fx in (24, 336) else ex, h - 10, 26 if fx in (24, 336) else 18, 7, "#5b6877", LINE, 2)
    # corpo
    body = [(70, 160), (110, 60), (180, 28), (250, 60), (290, 160)]
    c.poly_grad(body, "#e4eaf1", "#9aa8b8", 28, 160)
    c.poly([(250, 60), (290, 160), (232, 160), (214, 52)], (0, 0, 0, 40))
    c.poly([(86, 130), (274, 130), (280, 148), (80, 148)], "#e0a02e")
    # janela
    c.ellipse(180, 98, 34, 28, "#1e2f4a", LINE, 3)
    c.ellipse(168, 90, 11, 8, (255, 255, 255, 110))
    # motor / base
    c.poly([(86, 160), (274, 160), (248, 182), (112, 182)], "#5b6877", LINE, 2.4)
    c.poly([(140, 182), (220, 182), (206, 198), (154, 198)], "#2f3640", LINE, 2)
    c.line(body + [body[0]], LINE, 3)
    # escotilha
    c.rect(150, 118, 176, 132, "#c8d2dd", r=3)
    # luz
    c.glow(180, 24, 40, (120, 230, 255, 160), 0.8)
    c.ellipse(180, 28, 5, 5, "#8aefff", LINE, 1.4)
    save(c, "lander")


def beacon():
    w, h = 140, 330
    c = Canvas(w, h)
    c.glow(70, 70, 150, (120, 240, 255, 150), 0.9)
    c.poly([(30, h - 2), (110, h - 2), (96, h - 30), (44, h - 30)], "#4b5663", LINE, 2.6)
    c.poly([(48, h - 30), (92, h - 30), (80, 100), (60, 100)], "#8e9bab", LINE, 2.6)
    c.poly([(70, h - 30), (92, h - 30), (80, 100), (70, 100)], (0, 0, 0, 45))
    for y in (h - 80, h - 140, h - 200):
        c.rect(52, y, 88, y + 10, "#e0a02e")
    thick(c, [(60, 104), (30, 60)], 5, "#9aa8b8")
    thick(c, [(80, 104), (110, 60)], 5, "#9aa8b8")
    gem(c, 70, 100, 82, 22, "#6fe6ff", 0)
    for r_, a_ in ((46, 130), (62, 80)):
        c.line([(70 + r_ * math.cos(t / 40 * 2 * math.pi), 56 + r_ * 0.45 * math.sin(t / 40 * 2 * math.pi)) for t in range(41)], (140, 240, 255, a_), 2.6)
    save(c, "beacon")


def pickup():
    w, h = 64, 76
    c = Canvas(w, h)
    c.glow(32, 38, 60, (120, 255, 190, 170), 1.0)
    pts = [(32, 4), (54, 22), (48, 56), (32, 72), (16, 56), (10, 22)]
    c.poly_grad(pts, "#c8ffe0", "#1fbf7a", 4, 72)
    c.poly([(32, 4), (54, 22), (32, 34)], "#eafff4")
    c.poly([(54, 22), (48, 56), (32, 34)], "#3fe39b")
    c.poly([(32, 34), (48, 56), (32, 72), (16, 56)], "#18a468")
    c.poly([(10, 22), (32, 34), (16, 56)], "#7df2b8")
    c.line(pts + [pts[0]], "#0d3a2b", 2.4)
    c.line([(24, 14), (18, 24)], (255, 255, 255, 220), 2.2)
    save(c, "pickup_crystal")


def stalactite(name, w, h, crystal):
    c = Canvas(w, h)
    if crystal:
        for fx, fh, fw, tilt, col in ((0.3, 0.7, 0.14, 4, "#a56bff"), (0.55, 1.0, 0.17, -2, "#5ee7ff"), (0.78, 0.6, 0.12, -4, "#5ee7ff")):
            cx = w * fx
            tip = (cx + tilt, h * fh)
            c.glow(cx, h * fh * 0.6, h, hexc(col, 90), 0.6)
            c.poly([(cx - w * fw, 0), tip, (cx + w * fw, 0)], col)
            c.poly([(cx + w * fw, 0), tip, (cx + 1, 0)], shade(col, -0.3))
            c.poly([(cx - w * fw, 0), tip, (cx - w * fw * 0.2, h * fh * 0.4)], shade(col, 0.45))
            c.line([(cx - w * fw, 0), tip, (cx + w * fw, 0)], LINE, 2)
    else:
        for fx, fh, fw in ((0.25, 0.7, 0.2), (0.55, 1.0, 0.24), (0.82, 0.55, 0.15)):
            cx = w * fx
            c.poly([(cx - w * fw, 0), (cx + 3, h * fh), (cx + w * fw, 0)], "#4a3d47", LINE, 2.2)
            c.poly([(cx + w * fw, 0), (cx + 3, h * fh), (cx + 2, 0)], "#362b34")
    save(c, name)


def dust_mound(w=150, h=44):
    c = Canvas(w, h)
    pts = [(2, h - 2)] + [(2 + (w - 4) * i / 20, h - 4 - (h - 10) * math.sin(math.pi * i / 20) ** 1.4) for i in range(1, 20)] + [(w - 2, h - 2)]
    c.poly(pts, "#cdb89c")
    c.poly([pts[i] for i in range(10, 20)] + [(w - 2, h - 2), (w * 0.5, h - 2)], (150, 120, 96, 90))
    c.line(pts[2:-2], "#ecdcc0", 2.6)
    save(c, "dust_mound")


if __name__ == "__main__":
    rock("rock_small", 84, 52, 1)
    rock("rock_medium", 140, 92, 2)
    rock("rock_large", 210, 140, 3, "#54464e")
    crystal_cluster("crystal_cyan", 110, 140, "#5ee7ff", "#a56bff", 4)
    crystal_cluster("crystal_violet", 130, 170, "#a56bff", "#5ee7ff", 5)
    crystal_cluster("crystal_cyan_big", 170, 240, "#5ee7ff", "#7d8dff", 6)
    lamp_post(); antenna_mast(); solar_panel()
    crate("crate_a", 64, 64, 0); crate("crate_b", 92, 76, 1)
    radar_dish(); hab_dome(); pipe(); rover_wreck(); sign_arrow(); lander(); beacon(); pickup()
    stalactite("stalactite_rock", 120, 150, False); stalactite("stalactite_crystal", 120, 150, True)
    dust_mound()
    print("props ok")
