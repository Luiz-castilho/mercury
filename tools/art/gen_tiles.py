"""Atlas de tiles de Vênus (64x64, estilo vetorial) + TileSet (.tres) + catálogo (.gd).

Layout do atlas (colunas x linhas, cada célula 64px) -> mesmas coordenadas em tile_catalog.gd:
  linhas 0-3 : terreno 4x4 por material (rocha | poeira | cristal | metal), indexado pela MÁSCARA de bordas expostas
               bit1=topo bit2=direita bit4=baixo bit8=esquerda  ->  coluna = bx + idx%4, linha = idx//4
  linha  4   : variações do miolo (idx 0) para quebrar a repetição
  linha  5   : plataformas finas (one-way): rocha | cristal | metal, 4 peças cada (único, ponta-D, ponta-E, meio)
  linha  6   : espinhos de cristal (chão 0-2, teto 3-5)  -> perigo
Todos os miolos repetem sem emenda (detalhes ficam longe das bordas; ondulações têm período que divide 64).
"""
import math, os
import numpy as np
from vec import Canvas, hexc, mix, shade

T = 64
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "tiles")
TS_OUT = os.path.join(os.path.dirname(__file__), "..", "..", "levels", "platformer", "venus")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TS_OUT, exist_ok=True)

TOP, RIGHT, BOTTOM, LEFT = 1, 2, 4, 8
MATS = ["rock", "dust", "crystal", "metal"]

PAL = {
    "rock":    dict(base="#5a4b53", dark="#43363f", light="#78646f", line="#241c25", cap="#cdb89c", cap_dark="#a48d78", cap_hi="#ecdcc0", glow="#d9805a", R=12),
    "dust":    dict(base="#b79d85", dark="#9a8068", light="#d6c0a6", line="#7a6250", cap="#dcc7ad", cap_dark="#b79d85", cap_hi="#f2e2c8", glow="#ffd9a0", R=22),
    "crystal": dict(base="#3a3150", dark="#2a233c", light="#544778", line="#150f22", cap="#8d83b8", cap_dark="#5f5589", cap_hi="#bfe9ff", glow="#6fe6ff", R=12),
    "metal":   dict(base="#5f6b79", dark="#434d59", light="#8e9bab", line="#1d242d", cap="#9aa8b8", cap_dark="#6f7c8b", cap_hi="#d5e0ec", glow="#ffb347", R=6),
}


# ----------------------------------------------------------------------------- forma
def tile_shape(exposed, R):
    """Polígono do tile; cantos arredondados onde duas bordas adjacentes estão expostas."""
    t, r, b, l = [bool(exposed & m) for m in (TOP, RIGHT, BOTTOM, LEFT)]
    rtl, rtr, rbr, rbl = t and l, t and r, b and r, b and l
    pts = []

    def arc(cx, cy, a0, a1, n=8):
        return [(cx + R * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + R * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    pts += arc(R, R, 180, 270) if rtl else [(0, 0)]
    pts += arc(T - R, R, 270, 360) if rtr else [(T, 0)]
    pts += arc(T - R, T - R, 0, 90) if rbr else [(T, T)]
    pts += arc(R, T - R, 90, 180) if rbl else [(0, T)]
    return pts, (rtl, rtr, rbr, rbl)


def outline(c, exposed, rounded, R, color, w):
    """Contorno só nas bordas expostas (com o arco nos cantos arredondados)."""
    t, r, b, l = [bool(exposed & m) for m in (TOP, RIGHT, BOTTOM, LEFT)]
    rtl, rtr, rbr, rbl = rounded
    h = w  # metade fica fora do tile (cortada): desenha com 2x a largura

    def arc(cx, cy, a0, a1, n=10):
        return [(cx + R * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + R * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    if t:
        c.line([(R if rtl else 0, 0), (T - R if rtr else T, 0)], color, h * 2, False)
    if b:
        c.line([(R if rbl else 0, T), (T - R if rbr else T, T)], color, h * 2, False)
    if l:
        c.line([(0, R if rtl else 0), (0, T - R if rbl else T)], color, h * 2, False)
    if r:
        c.line([(T, R if rtr else 0), (T, T - R if rbr else T)], color, h * 2, False)
    if rtl: c.line(arc(R, R, 180, 270), color, h * 2, False)
    if rtr: c.line(arc(T - R, R, 270, 360), color, h * 2, False)
    if rbr: c.line(arc(T - R, T - R, 0, 90), color, h * 2, False)
    if rbl: c.line(arc(R, T - R, 90, 180), color, h * 2, False)


def wave(x, phase=0.0, amp=2.6, period=32.0):
    return amp * math.sin(2 * math.pi * x / period + phase)


# ----------------------------------------------------------------------------- detalhes do miolo
def details(c, mat, variant, rng):
    p = PAL[mat]
    n = {0: 2, 1: 4, 2: 3, 3: 4}[variant]
    for _ in range(n):
        x, y = rng.uniform(14, 50), rng.uniform(22, 52)
        if mat in ("rock", "dust"):
            kind = rng.choice(["pebble", "crack", "dimple"])
            if kind == "pebble":
                r = rng.uniform(3, 6)
                c.ellipse(x, y, r, r * 0.75, shade(p["base"], -0.12))
                c.ellipse(x - 0.8, y - 1, r * 0.55, r * 0.4, shade(p["base"], 0.16))
            elif kind == "crack":
                pts = [(x, y), (x + rng.uniform(4, 9), y + rng.uniform(3, 8)), (x + rng.uniform(8, 15), y + rng.uniform(1, 9))]
                c.line(pts, shade(p["base"], -0.38), 1.6)
            else:
                c.ellipse(x, y, 7, 3.6, shade(p["base"], -0.18))
                c.line([(x - 6, y + 2.2), (x, y + 3.8), (x + 6, y + 2.2)], shade(p["base"], 0.2), 1.3)
        elif mat == "crystal":
            col = rng.choice(["#5ee7ff", "#a56bff", "#5ee7ff"])
            h = rng.uniform(9, 17)
            w = rng.uniform(3.5, 5.5)
            tilt = rng.uniform(-3, 3)
            c.glow(x, y, 17, hexc(col, 110), 0.7)
            c.poly([(x - w, y + h / 2), (x + tilt, y - h / 2), (x + w, y + h / 2)], col)
            c.poly([(x + tilt, y - h / 2), (x + w, y + h / 2), (x + 0.5, y + h / 2)], shade(col, 0.5))
            c.line([(x - w, y + h / 2), (x + tilt, y - h / 2)], shade(col, -0.35), 1.2)
        else:  # metal: parafusos, grades e listras
            pass
    if mat == "metal":
        if variant == 1:       # grade de ventilação
            for i in range(5):
                c.rect(16, 22 + i * 7, 48, 25 + i * 7, shade(p["base"], -0.45), 1)
        elif variant == 2:     # listras de alerta
            stripes = Canvas(T, T)
            for i in range(-2, 6):
                stripes.poly([(10 + i * 12, 54), (18 + i * 12, 54), (28 + i * 12, 34), (20 + i * 12, 34)], "#e0a02e")
            stripes.clip_to([(10, 34), (54, 34), (54, 54), (10, 54)])
            c.paste_clip(stripes)
        elif variant == 3:     # luz de status
            c.glow(32, 38, 20, (255, 179, 71, 130), 0.9)
            c.ellipse(32, 38, 5, 5, "#ffcf7a", shade(p["line"], 0.1), 1.2)


# ----------------------------------------------------------------------------- terreno
def terrain_tile(mat, exposed, variant=0, seed=0):
    p = PAL[mat]
    R = p["R"]
    rng = np.random.default_rng(seed * 131 + exposed * 7 + variant * 1013 + MATS.index(mat) * 17)
    c = Canvas(T, T)
    shape, rounded = tile_shape(exposed, R)
    # miolo + detalhes (desenhados num canvas à parte e recortados pela forma)
    layer = Canvas(T, T)
    layer.rect(0, 0, T, T, p["base"])
    details(layer, mat, variant, rng)

    t, r, b, l = [bool(exposed & m) for m in (TOP, RIGHT, BOTTOM, LEFT)]
    if mat == "metal":
        # painel com friso: sempre desenha as juntas (mesmo entre tiles vizinhos)
        layer.rect(0, 0, T, 2, shade(p["base"], 0.18))
        layer.rect(0, 0, 2, T, shade(p["base"], 0.1))
        layer.rect(0, T - 2, T, T, shade(p["dark"], -0.1))
        layer.rect(T - 2, 0, T, T, shade(p["dark"], -0.1))
        for (cx, cy) in ((8, 8), (T - 8, 8), (8, T - 8), (T - 8, T - 8)):
            layer.ellipse(cx, cy, 2.2, 2.2, shade(p["base"], -0.25))
            layer.ellipse(cx - 0.5, cy - 0.5, 1.0, 1.0, shade(p["light"], 0.2))
        if t:
            layer.rect(0, 0, T, 11, p["cap"])
            layer.rect(0, 9, T, 12, p["cap_dark"])
            layer.rect(0, 0, T, 2.5, p["cap_hi"])
    else:
        if t:
            # camada de poeira no topo (borda ondulada, período 32 => emenda perfeita)
            cap_h = 15 if mat == "rock" else 12
            top = [(x, 0) for x in range(0, T + 1, 2)]
            wav = [(x, cap_h + wave(x, 0.6)) for x in range(T, -1, -2)]
            layer.poly(top + wav, p["cap"])
            shadow = [(x, cap_h + wave(x, 0.6)) for x in range(0, T + 1, 2)] + [(x, cap_h + 5 + wave(x, 0.6) * 0.6) for x in range(T, -1, -2)]
            layer.poly(shadow, shade(p["base"], -0.22))
            layer.poly([(x, cap_h - 4 + wave(x, 0.6)) for x in range(0, T + 1, 2)] + [(x, cap_h + wave(x, 0.6)) for x in range(T, -1, -2)], p["cap_dark"])
            layer.rect(0, 0, T, 3.5, p["cap_hi"])
            if mat == "crystal":
                for cx in (14, 41):
                    layer.poly([(cx - 4, 10), (cx, 0), (cx + 4, 10)], p["glow"])
        if r:   # lado voltado para o sol (direita): fio de luz quente
            layer.rect(T - 5, 6 if t else 0, T, T - (6 if b else 0), mix(p["base"], p["glow"], 0.35))
        if l:
            layer.rect(0, 6 if t else 0, 5, T - (6 if b else 0), shade(p["base"], -0.2))
        if b:   # sombra de baixo
            layer.rect(0, T - 9, T, T, shade(p["base"], -0.28))
            layer.rect(0, T - 9, T, T - 7, shade(p["base"], -0.4))
    layer.clip_to(shape)
    c.paste_clip(layer)
    outline(c, exposed, rounded, R, p["line"], 2.4 if mat != "dust" else 1.8)
    return c.result()


# ----------------------------------------------------------------------------- plataformas finas
def platform_tile(kind, has_l, has_r, seed=0):
    rng = np.random.default_rng(seed + 77)
    c = Canvas(T, T)
    x0 = 0 if has_l else 4
    x1 = T if has_r else T - 4
    if kind == "rock":
        base, line = "#5f4f58", "#241c25"
        c.rect(x0, 0, x1, 20, base, r=7 if not (has_l and has_r) else 0)
        c.rect(x0, 0, x1, 7, "#cdb89c", r=3 if not (has_l and has_r) else 0)
        c.rect(x0, 0, x1, 2.5, "#ecdcc0")
        c.rect(x0, 13, x1, 20, shade(base, -0.28))
        # pedras penduradas por baixo
        for cx in ((14, 44) if not (has_l and has_r) else (16, 48)):
            c.poly([(cx - 7, 19), (cx + 7, 19), (cx + rng.uniform(-3, 3), 30 + rng.uniform(0, 6))], shade(base, -0.2))
        edge = [(x0, 0), (x1, 0)]
        c.line([(x0 + (3 if not has_l else 0), 20), (x1 - (3 if not has_r else 0), 20)], line, 2)
    elif kind == "crystal":
        c.glow(32, 12, 40, (110, 230, 255, 90), 0.8)
        pts = [(x0, 2), (x1, 2), (x1 - (4 if not has_r else 0), 18), (x0 + (4 if not has_l else 0), 18)]
        c.poly_grad(pts, "#9be9ff", "#5a4fd0", 2, 18)
        for i in range(-1, 5):                      # facetas
            x = 6 + i * 16
            c.line([(x, 2), (x + 8, 18)], (255, 255, 255, 120), 1.2)
        c.line([(x0, 2), (x1, 2)], "#e9fbff", 2.4)
        c.line([(x0 + (3 if not has_l else 0), 18), (x1 - (3 if not has_r else 0), 18)], "#2a2380", 2)
        for cx in ((12, 50) if not (has_l and has_r) else (20, 44)):
            c.poly([(cx - 5, 18), (cx + 5, 18), (cx, 30)], "#7d6bff")
    else:  # metal (passarela)
        base, line = "#6a7684", "#1d242d"
        c.rect(x0, 0, x1, 12, base, r=2)
        c.rect(x0, 0, x1, 3, "#c1cddb")
        for i in range(0, T, 8):
            c.rect(i + 1, 5, i + 4, 11, shade(base, -0.45), 1)
        c.rect(x0, 10, x1, 13, shade(base, -0.35))
        # suportes
        for cx in ((10, 54) if not (has_l and has_r) else (32,)):
            c.poly([(cx - 3, 13), (cx + 3, 13), (cx + 1.5, 30), (cx - 1.5, 30)], shade(base, -0.3))
        # listra de alerta nas pontas
        if not has_l:
            c.poly([(x0, 0), (x0 + 9, 0), (x0 + 5, 12), (x0, 12)], "#e0a02e")
        if not has_r:
            c.poly([(x1 - 9, 0), (x1, 0), (x1, 12), (x1 - 5, 12)], "#e0a02e")
        c.line([(x0, 13), (x1, 13)], line, 1.8)
        if has_l != has_r or (not has_l and not has_r):
            c.glow((x0 + x1) / 2, 16, 26, (255, 190, 90, 80), 0.6)
    return c.result()


# ----------------------------------------------------------------------------- espinhos (perigo)
def spike_tile(variant, ceiling=False):
    rng = np.random.default_rng(900 + variant + (50 if ceiling else 0))
    c = Canvas(T, T)
    base_y = T if not ceiling else 0
    sgn = -1 if not ceiling else 1
    c.rect(0, T - 10 if not ceiling else 0, T, T if not ceiling else 10, "#3a2630")
    n = 4 + variant
    for i in range(n):
        cx = (i + 0.5) * T / n + rng.uniform(-3, 3)
        h = rng.uniform(24, 46) if i % 2 == 0 else rng.uniform(14, 30)
        w = rng.uniform(7, 10)
        by = base_y + (-8 if not ceiling else 8)
        tip = (cx + rng.uniform(-2.5, 2.5), by + sgn * h)
        col = "#ff5d4a"
        c.glow(cx, by + sgn * h * 0.5, 22, (255, 90, 70, 110), 0.6)
        c.poly([(cx - w, by), tip, (cx + w, by)], col)
        c.poly([tip, (cx + w, by), (cx + 1, by)], shade(col, -0.28))
        c.poly([(cx - w, by), tip, (cx - 1.5, by + sgn * h * 0.3)], shade(col, 0.35))
        c.line([(cx - w, by), tip, (cx + w, by)], "#2a1018", 1.6)
    return c.result()


# ----------------------------------------------------------------------------- atlas + saídas
def build():
    COLS, ROWS = 16, 7
    atlas = np.zeros((ROWS * T, COLS * T, 4), np.uint8)
    from PIL import Image
    A = Image.fromarray(atlas, "RGBA")
    solid_tiles, oneway_tiles, free_tiles = [], [], []

    def put(img, cx, cy):
        A.paste(img, (cx * T, cy * T))

    for m, mat in enumerate(MATS):
        for idx in range(16):
            put(terrain_tile(mat, idx, 0, seed=m), m * 4 + idx % 4, idx // 4)
            solid_tiles.append((m * 4 + idx % 4, idx // 4))
        for v in range(1, 4):
            put(terrain_tile(mat, 0, v, seed=m), m * 4 + v - 1, 4)
            solid_tiles.append((m * 4 + v - 1, 4))
    for k, kind in enumerate(["rock", "crystal", "metal"]):
        for i, (hl, hr) in enumerate([(False, False), (True, False), (False, True), (True, True)]):
            put(platform_tile(kind, hl, hr, seed=k), k * 4 + i, 5)
            oneway_tiles.append((k * 4 + i, 5))
    for v in range(3):
        put(spike_tile(v, False), v, 6)
        put(spike_tile(v, True), 3 + v, 6)
        free_tiles += [(v, 6), (3 + v, 6)]
    A.save(os.path.join(OUT, "tileset.png"))
    write_tileset_tres(solid_tiles, oneway_tiles, free_tiles)
    A.crop((0, 0, 1024, 448)).save("/home/claude/work/preview_tiles.png")


def write_tileset_tres(solid, oneway, free):
    h = T // 2
    sq = f"PackedVector2Array(-{h}, -{h}, {h}, -{h}, {h}, {h}, -{h}, {h})"
    slab = f"PackedVector2Array(-{h}, -{h}, {h}, -{h}, {h}, -{h - 18}, -{h}, -{h - 18})"
    L = []
    L.append('[gd_resource type="TileSet" load_steps=3 format=3]\n')
    L.append('[ext_resource type="Texture2D" path="res://assets/environments/venus/tiles/tileset.png" id="1_tex"]\n')
    L.append('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_merc"]')
    L.append('texture = ExtResource("1_tex")')
    L.append('texture_region_size = Vector2i(64, 64)')
    for (x, y) in solid:
        L.append(f"{x}:{y}/0 = 0")
        L.append(f"{x}:{y}/0/physics_layer_0/polygon_0/points = {sq}")
    for (x, y) in oneway:
        L.append(f"{x}:{y}/0 = 0")
        L.append(f"{x}:{y}/0/physics_layer_1/polygon_0/points = {slab}")
        L.append(f"{x}:{y}/0/physics_layer_1/polygon_0/one_way = true")
    for (x, y) in free:
        L.append(f"{x}:{y}/0 = 0")
    L.append("")
    L.append("[resource]")
    L.append("tile_size = Vector2i(64, 64)")
    L.append("physics_layer_0/collision_layer = 1")
    L.append("physics_layer_0/collision_mask = 0")
    L.append("physics_layer_1/collision_layer = 32")
    L.append("physics_layer_1/collision_mask = 0")
    L.append('sources/0 = SubResource("TileSetAtlasSource_merc")')
    with open(os.path.join(TS_OUT, "venus_tileset.tres"), "w") as f:
        f.write("\n".join(L) + "\n")


if __name__ == "__main__":
    build()
    print("tiles ok")
