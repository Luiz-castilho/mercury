"""Fundo em camadas (parallax) de Vênus, estilo vetorial. Todas as camadas repetem sem emenda na horizontal.
Saída: assets/environments/venus/backgrounds/bg_*.png
"""
import math, os
import numpy as np
from PIL import Image
from vec import Canvas, hexc, mix, shade, vgrad, smooth_noise_1d, SS

W = 1920
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "backgrounds")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

SUN = (1380, 690)        # posição do sol no céu (px da imagem do céu)


def ridge(base, amp, seed, craters=(), step=8, octaves=((1, 1.0), (2, 0.55), (3, 0.35), (5, 0.18), (9, 0.08)), h=None):
    """Perfil do terreno (lista de (x,y)) periódico em W; 'craters' = [(cx, largura, profundidade)]."""
    n = W // step
    noise = smooth_noise_1d(n, seed, octaves)
    pts = []
    for i in range(n + 1):
        x = i * step
        y = base - amp * noise[i % n]
        for cx, cw, cd in craters:
            for dx in (-W, 0, W):                      # soma cópias deslocadas => perfil periódico
                u = (x + dx - cx) / cw
                y += cd * (math.exp(-u * u * 2.2) * 1.0 - 0.55 * math.exp(-((abs(u) - 1.05) / 0.28) ** 2))
        pts.append((x, y))
    return pts


def fill_below(pts, bottom):
    return pts + [(W, bottom), (0, bottom)]


def rim_light(c, pts, color, width, side_bias=True):
    """Linha de luz do sol no topo da silhueta, mais forte nas encostas viradas para o sol (direita)."""
    soft = hexc(color)[:3] + (int(hexc(color)[3] * 0.38),)
    c.line(pts, soft, width * 0.8)
    seg = []
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        slope = (y1 - y0) / max(1, (x1 - x0))          # <0 = subindo para a direita (encosta virada para a esquerda)
        facing_sun = slope < 0.15                       # sol à direita: encosta que sobe para a direita pega luz
        if facing_sun:
            seg.append([(x0, y0), (x1, y1)])
        else:
            if len(seg) > 0:
                seg.append(None)
    cur = []
    for s in seg:
        if s is None:
            if len(cur) > 1:
                c.line(cur, color, width)
            cur = []
        else:
            if not cur:
                cur.append(s[0])
            cur.append(s[1])
    if len(cur) > 1:
        c.line(cur, color, width)


def facets(c, pts, bottom, dark, light, count, seed, depth=(30, 140)):
    """Facetas triangulares (sombras/luzes) sob a silhueta -> volume sem textura."""
    r = np.random.default_rng(seed)
    for _ in range(count):
        i = r.integers(0, len(pts) - 6)
        a, b = pts[i], pts[i + r.integers(2, 6)]
        d = r.uniform(*depth)
        tip = ((a[0] + b[0]) / 2 + r.uniform(-30, 30), max(a[1], b[1]) + d)
        col = dark if r.random() < 0.65 else light
        c.poly([a, b, tip], col)


def crater_face(c, cx, cy, rx, ry, dark, rim, lit):
    """Cratera enxergada de longe: bacia escura, parede de fundo sombreada e borda da frente iluminada."""
    n = 48
    ring = [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]
    c.poly(ring, rim)
    inner = [(cx + rx * 0.86 * math.cos(2 * math.pi * i / n), cy + ry * 0.80 * math.sin(2 * math.pi * i / n) + 4) for i in range(n)]
    c.poly(inner, dark)
    wall = [(cx + rx * 0.86 * math.cos(math.pi * i / 24 + math.pi), cy + ry * 0.80 * math.sin(math.pi * i / 24 + math.pi) + 4) for i in range(25)]
    c.poly(wall + [(cx + rx * 0.86, cy + 10), (cx - rx * 0.86, cy + 10)], shade(dark, -0.25))
    front = [(cx + rx * math.cos(math.pi * i / 24), cy + ry * math.sin(math.pi * i / 24)) for i in range(25)]
    c.line(front, lit, 4)
    # um morrinho central
    c.poly([(cx - rx * 0.12, cy + ry * 0.42), (cx, cy + ry * 0.05), (cx + rx * 0.14, cy + ry * 0.42)], shade(dark, 0.12))


def pglow(c, cx, cy, r, color, strength=1.0):
    for dx in (-W, 0, W):
        if cx + dx + r > 0 and cx + dx - r < W:
            c.glow(cx + dx, cy, r, color, strength)


def make_sky():
    H = 1200
    c = Canvas(W, H, edge_fade=False)
    # gradiente do espaço profundo ao horizonte quente
    stops = [(0.0, "#04050d"), (0.42, "#0a0d22"), (0.70, "#1d1830"), (0.88, "#4a2a38"), (1.0, "#86483a")]
    g = Image.new("RGBA", c.im.size)
    for (t0, c0), (t1, c1) in zip(stops[:-1], stops[1:]):
        band = vgrad(c.im.size, c0, c1, t0 * H * SS, t1 * H * SS)
        mask = Image.new("L", c.im.size, 0)
        mask.paste(255, (0, int(t0 * H * SS), c.im.size[0], int(t1 * H * SS) + 1))
        g.paste(band, (0, 0), mask)
    c.im.alpha_composite(g)

    # faixa de poeira estelar suave (diagonal)
    for i in range(7):
        cx = 200 + i * 260 + rng.uniform(-40, 40)
        cy = 260 + i * 70 + rng.uniform(-30, 30)
        pglow(c, cx, cy, rng.uniform(240, 360), (120, 110, 190, 70), 0.55)

    # estrelas (duplica nas bordas para a emenda ficar perfeita)
    for _ in range(420):
        x, y = rng.uniform(0, W), rng.uniform(0, H * 0.82)
        fade = 1 - y / (H * 0.9)
        r = rng.choice([0.9, 1.2, 1.6, 2.2], p=[0.5, 0.3, 0.15, 0.05])
        col = mix("#ffffff", rng.choice(["#9fc6ff", "#ffd9a0", "#ffffff"]), 0.5)
        col = col[:3] + (int(255 * min(1, 0.35 + fade)),)
        for dx in (0, -W, W):
            if -6 < x + dx < W + 6:
                c.ellipse(x + dx, y, r, r, col)
                if r > 1.5:
                    c.glow(x + dx, y, r * 5, (200, 220, 255, 110), 0.6)

    # o Sol: grande e baixo (visto de Vênus ele é ~3x maior)
    sx, sy = SUN
    pglow(c, sx, sy, 760, (255, 150, 70, 120), 0.9)
    pglow(c, sx, sy, 420, (255, 190, 110, 160), 1.0)
    pglow(c, sx, sy, 230, (255, 230, 170, 255), 1.0)
    c.ellipse(sx, sy, 92, 92, "#fff2c7")
    c.ellipse(sx, sy, 78, 78, "#fffbe8")
    # coroa em anéis finos
    for r_, a_ in ((112, 70), (136, 40), (170, 22)):
        c.line([(sx + r_ * math.cos(t / 60 * 2 * math.pi), sy + r_ * math.sin(t / 60 * 2 * math.pi)) for t in range(61)],
               (255, 220, 160, a_), 2.5)
    c.result().save(os.path.join(OUT, "bg_sky.png"))
    return c.result()


def make_far():
    H = 820
    c = Canvas(W, H, edge_fade=False)
    pts = ridge(base=330, amp=70, seed=11, craters=[(520, 280, 70), (1480, 340, 90)])
    body = fill_below(pts, H)
    c.poly_grad(body, "#5a4a62", "#2a2335", 250, H)
    facets(c, pts, H, "#4b3d56", "#6a5872", 34, 5, (30, 110))
    # neblina de calor perto da base (profundidade)
    c.rect(0, H - 220, W, H, (24, 20, 32, 120))
    rim_light(c, pts, (255, 170, 110, 200), 3)
    # segunda cordilheira, mais baixa e mais clara
    pts2 = ridge(base=470, amp=55, seed=23, craters=[(1000, 240, 55)])
    c.poly_grad(fill_below(pts2, H), "#6c5764", "#352b3e", 400, H)
    facets(c, pts2, H, "#5b4958", "#7d6574", 28, 9, (25, 90))
    rim_light(c, pts2, (255, 190, 130, 220), 3)
    img = c.result()
    img.save(os.path.join(OUT, "bg_far.png"))
    return img


def make_mid():
    H = 780
    c = Canvas(W, H, edge_fade=False)
    pts = ridge(base=300, amp=90, seed=31, craters=[(380, 230, 80), (1250, 300, 100)])
    c.poly_grad(fill_below(pts, H), "#7a6460", "#3b2e38", 220, H)
    facets(c, pts, H, "#5c4a52", "#957b72", 40, 13, (40, 150))
    rim_light(c, pts, (255, 200, 140, 235), 3.5)
    for cx, rx, ry in ((520, 250, 40), (1500, 190, 30)):
        ry_ = min(pts, key=lambda p: abs(p[0] - cx))[1]
        crater_face(c, cx, ry_ + 52, rx, ry, "#2e2230", "#8c7470", (255, 205, 150, 230))
    # formações em cristal à distância (brilho discreto)
    for cx, cy, col in ((640, 0, "#69e6ff"), (1560, 0, "#b48cff")):
        # encontra y do perfil
        yy = min(pts, key=lambda p: abs(p[0] - cx))[1] + 10
        for k, (dx, hh) in enumerate(((-18, 54), (0, 82), (20, 46))):
            base_pt = cx + dx
            c.poly([(base_pt - 10, yy), (base_pt, yy - hh), (base_pt + 10, yy)], hexc(col, 220))
            c.poly([(base_pt, yy - hh), (base_pt + 10, yy), (base_pt + 2, yy)], shade(col, 0.45))
        c.glow(cx, yy - 40, 90, hexc(col, 120), 0.8)
    c.rect(0, H - 120, W, H, (30, 22, 34, 90))
    img = c.result()
    img.save(os.path.join(OUT, "bg_mid.png"))
    return img


def make_near():
    H = 640
    c = Canvas(W, H, edge_fade=False)
    # lajes/pilares de rocha escura em silhueta
    pts = ridge(base=330, amp=110, seed=41, octaves=((1, 1.0), (3, 0.6), (5, 0.4), (8, 0.25), (13, 0.12)))
    body = fill_below(pts, H)
    c.poly_grad(body, "#3a2d36", "#1c1620", 230, H)
    facets(c, pts, H, "#2a2029", "#4d3a42", 46, 17, (40, 160))
    rim_light(c, pts, (240, 150, 100, 230), 4)
    # algumas torres de rocha (spires) por cima
    sp = np.random.default_rng(3)
    for cx in (220, 700, 1100, 1700):
        yy = min(pts, key=lambda p: abs(p[0] - cx))[1] + 20
        w, hgt = sp.uniform(60, 110), sp.uniform(130, 230)
        poly = [(cx - w / 2, yy), (cx - w * 0.28, yy - hgt * 0.7), (cx - w * 0.05, yy - hgt), (cx + w * 0.2, yy - hgt * 0.62),
                (cx + w / 2, yy)]
        c.poly_grad(poly, "#43343c", "#241b26", yy - hgt, yy)
        c.poly([poly[2], poly[3], poly[4], (cx + 6, yy)], (20, 14, 22, 140))
        c.line([poly[1], poly[2], poly[3]], (255, 170, 120, 230), 3.5)
    img = c.result()
    img.save(os.path.join(OUT, "bg_near.png"))
    return img


def make_fore():
    """Camada À FRENTE do jogador: silhuetas bem escuras nas bordas de baixo (só ambientação)."""
    H = 210
    c = Canvas(W, H, edge_fade=False)
    pts = ridge(base=150, amp=45, seed=53, octaves=((2, 1.0), (4, 0.6), (7, 0.4), (12, 0.2)))
    c.poly(fill_below(pts, H), "#0a0810")
    # cristais escuros nascendo das rochas com ponta brilhando
    r = np.random.default_rng(9)
    for cx in (150, 520, 880, 1290, 1640):
        yy = min(pts, key=lambda p: abs(p[0] - cx))[1] + 8
        for dx, hh in ((-30, r.uniform(34, 56)), (0, r.uniform(56, 86)), (32, r.uniform(30, 48))):
            x = cx + dx
            c.poly([(x - 20, yy), (x - 4, yy - hh), (x + 20, yy)], "#0d0b16")
            c.line([(x - 4, yy - hh), (x + 20, yy)], (110, 170, 255, 150), 3)
    rim_light(c, pts, (180, 110, 90, 150), 2.5)
    img = c.result()
    img.save(os.path.join(OUT, "bg_fore.png"))
    return img


if __name__ == "__main__":
    sky, far, mid, near, fore = make_sky(), make_far(), make_mid(), make_near(), make_fore()
    # prévia 1920x1080 (câmera na posição mais baixa): sky em y=-120, far em 260, mid em 320, near em 440, fore em 780
    prev = Image.new("RGBA", (W, 1080), (0, 0, 0, 255))
    for im, y in ((sky, -120), (far, 260), (mid, 320), (near, 470), (fore, 870)):
        prev.alpha_composite(im, (0, max(0, y)) if y >= 0 else (0, 0)) if y >= 0 else prev.alpha_composite(im.crop((0, -y, W, im.height)), (0, 0))
    prev.save("/home/claude/work/preview_bg.png")
    print("ok")
