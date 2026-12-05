"""Desenha o layout da fase de Vênus (ASCII), valida o caminho (BFS) e gera:
   levels/platformer/venus/venus_layout.gd   (mapa + props, lido pela fase em tempo de execução)
   /tmp prévia em PNG da fase inteira (só para conferir)

Legenda do mapa:
  .  vazio          #  rocha          D  poeira        C  cristal        M  metal
  -  plataforma de rocha (one-way)    ~  plataforma de cristal           =  passarela de metal
  ^  espinhos no chão (perigo)        v  espinhos no teto (perigo)
  g  bloco de ancoragem do gancho
  E  monstro vulcânico     V  fenda vulcânica (erupção periódica)
  P  início do jogador    G  chegada (farol)    r  recurso para coletar
"""
import os, sys, random, hashlib
import numpy as np
from PIL import Image

OX = 36                      # largura do trecho novo do gancho (empurra o final da fase)
W, H = 160 + OX, 30
T = 64
OUT_GD = os.path.join(os.path.dirname(__file__), "..", "..", "levels", "platformer", "venus", "venus_layout.gd")
ASSETS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus")

g = [["."] * W for _ in range(H)]
SOLID = "#DCM"
ONEWAY = "-~="


def put(x, y, ch):
    if 0 <= x < W and 0 <= y < H:
        g[y][x] = ch


def rect(x0, y0, x1, y1, ch):          # inclusivo
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, ch)


def ground(x0, x1, top, cap="#"):
    """Terreno do 'top' até o fundo: 2 linhas do material 'cap' por cima e rocha por baixo."""
    rect(x0, top, x1, top + 1, cap)
    rect(x0, top + 2, x1, H - 1, "#")


def plat(x0, x1, y, ch):
    rect(x0, y, x1, y, ch)


# ------------------------------------------------------------------ limites do mundo
rect(0, 0, 1, H - 1, "#")                 # parede esquerda
rect(W - 2, 0, W - 1, H - 1, "#")         # parede direita
rect(0, H - 1, W - 1, H - 1, "#")         # leito de rocha

# ------------------------------------------------------------------ Z1  Pouso
ground(2, 20, 22, "D")
ground(21, 24, 21, "D")
ground(25, 30, 20, "#")
put(15, 21, "P")
put(12, 20, "r"); put(23, 19, "r")

# ------------------------------------------------------------------ Z2  Cratera
rect(31, 27, 49, H - 1, "#")              # fundo da cratera
rect(31, 26, 49, 26, "^")                 # chão de espinhos de cristal
plat(32, 34, 21, "="); plat(38, 40, 19, "~"); plat(44, 46, 21, "=")
put(33, 19, "r"); put(39, 17, "r"); put(45, 19, "r")

# ------------------------------------------------------------------ Z3  Posto avançado + gruta
ground(50, 53, 20, "#")
ground(54, 66, 22, "D")
rect(56, 0, 66, 14, "#"); rect(56, 15, 66, 16, "C")      # teto da gruta (5 tiles livres abaixo)
put(61, 21, "^"); put(62, 21, "^")                        # pequeno obstáculo de espinhos
put(60, 20, "r"); put(64, 19, "r")

# ------------------------------------------------------------------ Z4  Poço vertical
ground(67, 76, 22, "D")
plat(68, 70, 20, "-"); plat(74, 76, 18, "-"); plat(80, 82, 16, "-")
plat(74, 76, 14, "-"); plat(68, 70, 12, "-"); plat(74, 76, 10, "-")
put(75, 16, "r"); put(75, 12, "r"); put(69, 10, "r")

# parede/penhasco e Estação (convés de metal)
rect(83, 10, 97, H - 1, "#")
rect(78, 8, 97, 9, "M")
# gruta de cristal (secreta): túnel x83..95, linhas 13..15, piso em 16
rect(83, 12, 95, 15, ".")                      # caverna mais alta (4 tiles livres) para dar espaço ao pulo
rect(83, 16, 95, 17, "C")
put(90, 15, "^"); put(91, 15, "^")
for x in (86, 89, 93, 94):
    put(x, 14, "r")
put(86, 6, "r")
put(93, 7, "M")                            # degrau de metal na estação

# ------------------------------------------------------------------ Z5  Cânion
rect(98, 27, 123, H - 1, "#")
rect(98, 26, 123, 26, "^")
plat(100, 102, 9, "="); plat(106, 108, 7, "~"); plat(112, 114, 9, "="); plat(118, 120, 7, "~")
for x, y in ((101, 7), (107, 5), (113, 7), (119, 5)):
    put(x, y, "r")

# ------------------------------------------------------------------ Z6  Mesa + ABISMO DO GANCHO + pilares
ground(124, 127, 8, "D")
# abismo sem nenhuma plataforma: só dá para atravessar balançando de gancho em gancho (tecla E)
rect(128, 27, 160, H - 1, "#"); rect(128, 26, 160, 26, "^")
for ax, ay in ((132, 4), (138, 3), (144, 4), (150, 3), (156, 4)):
    put(ax, ay, "g")
ground(161, 163, 8, "D")                       # chão de pouso depois do último gancho
put(162, 7, "h")
# pilares (deslocados pelo abismo novo)
rect(128 + OX, 27, 131 + OX, H - 1, "#"); rect(128 + OX, 26, 131 + OX, 26, "^")
ground(132 + OX, 134 + OX, 8, "#")
rect(135 + OX, 27, 138 + OX, H - 1, "#"); rect(135 + OX, 26, 138 + OX, 26, "^")
ground(139 + OX, 141 + OX, 10, "#")
rect(142 + OX, 27, 144 + OX, H - 1, "#"); rect(142 + OX, 26, 144 + OX, 26, "^")
ground(145 + OX, 147 + OX, 8, "#")
ground(148 + OX, 157 + OX, 8, "D")
put(133 + OX, 6, "r"); put(140 + OX, 8, "r"); put(146 + OX, 6, "r")
put(153 + OX, 7, "G")

# ------------------------------------------------------------------ monstros vulcânicos (5) e voadores (3)
for ex, ey in ((23, 20), (29, 19), (62, 21), (89, 7), (155 + OX, 7)):
    put(ex, ey, "E")
for fx, fy in ((40, 12), (108, 11), (136 + OX, 10)):
    put(fx, fy, "F")

# ------------------------------------------------------------------ corações (curam 1 de vida)
for hx, hy in ((52, 19), (79, 7), (95, 15), (125, 7)):
    put(hx, hy, "h")

# ------------------------------------------------------------------ fendas vulcânicas (gêiseres)
for vx, vy in ((55, 21), (75, 21), (96, 7), (150 + OX, 7)):
    put(vx, vy, "V")

WIND_ZONES = [[98, 0, 124, 27, -170.0], [128 + OX, 0, 148 + OX, 27, 190.0], [67, 6, 83, 22, -130.0]]

def _check_cells():
    for yy in range(H):
        for xx in range(W):
            c = g[yy][xx]
            if c in "EFVhrgPGB" and g[yy][xx] != "." and g[yy][xx] in SOLID:
                print("ERRO: item dentro do terreno", c, xx, yy)
            if c in "EFVhrgPGB" and (yy > 0) and False:
                pass
            if c in "EV" and not (g[yy + 1][xx] in SOLID or g[yy + 1][xx] in ONEWAY):
                print("AVISO: sem chão embaixo", c, xx, yy)
            if c == "F" and any(g[yy + dy][xx + dx] in SOLID for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
                print("AVISO: voador encostado no terreno", xx, yy)


_check_cells()

LAYOUT = ["".join(r) for r in g]


# ------------------------------------------------------------------ validação (BFS aproximado)
def ch(x, y):
    return g[y][x] if 0 <= x < W and 0 <= y < H else "#"


def solid(x, y):
    return ch(x, y) in SOLID


def free(x, y):
    return ch(x, y) not in SOLID + ONEWAY


def standable(x, y):
    return free(x, y) and free(x, y - 1) and ch(x, y) not in "^v" and (solid(x, y + 1) or ch(x, y + 1) in ONEWAY)


def reachable():
    start = next((x, y) for y in range(H) for x in range(W) if g[y][x] == "P")
    goal = next((x, y) for y in range(H) for x in range(W) if g[y][x] == "G")
    cells = {(x, y) for y in range(H) for x in range(W) if standable(x, y)}
    seen, stack = {start}, [start]
    while stack:
        x, y = stack.pop()
        for x2 in range(x - 6, x + 7):
            for y2 in range(y - 2, y + 12):
                if (x2, y2) in seen or (x2, y2) not in cells:
                    continue
                dx, up = abs(x2 - x), y - y2
                lim = 6 if up < 0 else (5 if up == 0 else 4)
                if up > 2 or dx > lim:
                    continue
                if dx == 0 and up > 0 and not free(x, y2 - 1):
                    continue
                # parede entre os dois pontos na altura da cabeça?
                hy = min(y, y2) - 1
                if any(solid(xx, hy) or solid(xx, hy - 1) for xx in range(min(x, x2) + 1, max(x, x2))):
                    continue
                seen.add((x2, y2)); stack.append((x2, y2))
    # ---- ganchos: célula -> gancho -> gancho -> célula (alcances generosos, em tiles)
    anchors = [(x, y) for y in range(H) for x in range(W) if g[y][x] == "g"]
    reach = set(seen)
    changed = True
    hooked = set()
    while changed:
        changed = False
        for (x, y) in list(reach):
            for (ax, ay) in anchors:
                if (ax, ay) in hooked:
                    continue
                if ((x - ax) ** 2 + (y - ay) ** 2) ** 0.5 <= 11 and ay < y - 1:
                    hooked.add((ax, ay)); changed = True
        for (ax, ay) in list(hooked):
            for (bx, by) in anchors:
                if (bx, by) not in hooked and ((ax - bx) ** 2 + (ay - by) ** 2) ** 0.5 <= 7.5:
                    hooked.add((bx, by)); changed = True
            for (cx, cy) in cells:
                if (cx, cy) not in reach and ((ax - cx) ** 2 + (ay - cy) ** 2) ** 0.5 <= 8.5 and cy >= ay + 2:
                    # continua andando dali
                    reach.add((cx, cy)); changed = True
                    stack2 = [(cx, cy)]
                    while stack2:
                        x0, y0 = stack2.pop()
                        for x2 in range(x0 - 6, x0 + 7):
                            for y2 in range(y0 - 2, y0 + 12):
                                if (x2, y2) in reach or (x2, y2) not in cells:
                                    continue
                                dx, up = abs(x2 - x0), y0 - y2
                                if up > 2 or dx > (6 if up < 0 else 5 if up == 0 else 4):
                                    continue
                                reach.add((x2, y2)); stack2.append((x2, y2))
    seen = reach
    return start, goal, cells, seen


def report():
    start, goal, cells, seen = reachable()
    ok = any(abs(x - goal[0]) <= 1 and abs(y - goal[1]) <= 1 for x, y in seen)
    print("início", start, "| chegada", goal, "| alcançável:", ok)
    bad = []
    for y in range(H):
        for x in range(W):
            if g[y][x] == "r":
                if not any((x + dx, y + dy) in seen for dx in range(-2, 3) for dy in range(0, 4)):
                    bad.append((x, y))
    print("recursos:", sum(r.count("r") for r in LAYOUT), "| sem acesso:", bad)
    return ok


# ------------------------------------------------------------------ props (mão + espalhados)
def h(x, y, n):
    return int(hashlib.md5(f"{x},{y},{n}".encode()).hexdigest()[:6], 16)


HAND = [
    # nome, x (centro, em tiles), y (superfície em tiles), z
    ("lander", 7.9, 22, -3), ("tech_pillar", 27.6, 20, -2), ("sign_arrow", 17.3, 22, -1), ("rover_wreck", 20.0, 22, -1),
    ("antenna_mast", 51.4, 20, -2), ("lamp_post", 57.6, 22, -1), ("crate_a", 59.8, 22, -1), ("crate_b", 61.8, 22, -1),
    ("pipe", 64.2, 22, -2),
    ("lamp_post", 78.9, 8, -1), ("radar_dish", 82.0, 8, -2), ("lamp_post", 86.4, 8, -1), ("hab_dome", 90.0, 8, -2),
    ("crate_a", 93.2, 7, -1), ("solar_panel", 95.4, 8, -2),
    ("sign_arrow", 125.6, 8, -1), ("tech_pillar", 127.0, 8, -2), ("rock_spire", 99.0, 8, -1), ("crystal_violet", 169.0, 8, -1), ("crystal_cyan", 176.0, 10, -1),
    ("crystal_violet", 182.0, 8, -1),
    ("lamp_post", 186.2, 8, -1), ("crystal_cyan_big", 184.8, 8, -1), ("beacon", 189.0, 8, -1),
    # gruta de cristal (piso na linha 16)
    ("crystal_violet", 87.6, 16, -1), ("crystal_cyan", 92.4, 16, -1), ("crystal_cyan_big", 94.8, 16, -1),
    # teto: estalactites (âncora no topo)
    ("stalactite_rock", 58.0, 17, -1), ("stalactite_crystal", 61.6, 17, -1), ("stalactite_rock", 64.6, 17, -1),
    ("stalactite_crystal", 85.2, 12, -1), ("stalactite_rock", 88.2, 12, -1), ("stalactite_crystal", 92.8, 12, -1),
]
NO_SCATTER = [(0, 15), (50, 54), (56, 67), (77, 98), (148 + OX, 156 + OX)]


def scatter():
    rng = random.Random(42)
    props = []
    x = 3
    while x < W - 3:
        x += rng.randint(3, 7)
        if any(a <= x <= b for a, b in NO_SCATTER):
            continue
        # procura a superfície (primeira célula sólida exposta em cima), de baixo para cima nas 30 linhas
        y = next((yy for yy in range(H) if solid(x, yy) and free(x, yy - 1) and ch(x, yy - 1) not in "^vP"), None)
        if y is None or y < 6 and not (124 <= x <= 160):
            continue
        if ch(x, y - 1) == "r":
            continue
        pick = rng.random()
        name = ("rock_small" if pick < 0.28 else "rock_medium" if pick < 0.46 else "dust_mound" if pick < 0.58
                else "crystal_cyan" if pick < 0.70 else "crystal_violet" if pick < 0.76 else "rock_large" if pick < 0.82
                else "rock_spire" if pick < 0.90 else "lava_rock" if pick < 0.95 else "plant")
        props.append((name, x + rng.uniform(-0.3, 0.3), y, -1))
    return props


def fit_props(props):
    """Garante que cada prop apoie INTEIRO no chão (ou no teto, p/ estalactites): ajusta x para dentro da quina ou descarta."""
    out, dropped = [], []
    for name, px, py, z in props:
        w = Image.open(os.path.join(ASSETS, "props", name + ".png")).width / T
        hang = name.startswith("stalactite")
        if hang:
            sup = lambda x, py=py: solid(x, py - 1) and not solid(x, py)
        else:
            sup = lambda x, py=py: solid(x, py) and not solid(x, py - 1)
        a = b = int(px // 1)
        if not sup(a):
            dropped.append((name, px, py)); continue
        while sup(a - 1):
            a -= 1
        while sup(b + 1):
            b += 1
        lo, hi = a, b + 1
        if w > hi - lo:
            dropped.append((name, px, py)); continue
        out.append((name, min(max(px, lo + w / 2), hi - w / 2), py, z))
    print("props descartados (não cabiam):", [(n, round(x, 1)) for n, x, _ in dropped])
    return out


def write_gd(props):
    L = ["class_name VenusLayout",
         "extends RefCounted",
         "## GERADO por tools/art/gen_level_layout.py - mas pode editar à mão à vontade.",
         "## Legenda: . vazio | # rocha | D poeira | C cristal | M metal | - ~ = plataformas (one-way)",
         "##          ^ espinhos (chão) | v espinhos (teto) | P início | G chegada | r recurso",
         "", "const MAP: Array[String] = ["]
    for row in LAYOUT:
        L.append(f'\t"{row}",')
    L.append("]\n")
    L.append("## Props soltos: [nome do PNG em assets/environments/venus/props, x (tiles), y (superfície, tiles), z_index]")
    L.append("## Nomes que começam com \"stalactite\" ancoram no TOPO (pendurados no teto); os demais, na base.")
    L.append("const PROPS: Array = [")
    for n, px, py, z in props:
        L.append(f'\t["{n}", {px:.2f}, {py}, {z}],')
    L.append("]\n")
    L.append("## Rajadas de vento: [x0, y0, x1, y1, força em px/s] (tiles). Negativo = sopra para a esquerda.")
    L.append("const WIND_ZONES: Array = [")
    for z in WIND_ZONES:
        L.append(f"\t{z},")
    L.append("]")
    os.makedirs(os.path.dirname(OUT_GD), exist_ok=True)
    with open(OUT_GD, "w") as f:
        f.write("\n".join(L) + "\n")


# ------------------------------------------------------------------ prévia (mesma lógica de autotile do GDScript)
def render(props):
    atlas = Image.open(os.path.join(ASSETS, "tiles", "tileset.png")).convert("RGBA")
    S = T
    img = Image.new("RGBA", (W * S, H * S), (12, 12, 24, 255))
    for x0 in range(0, W * S, 1920):
        img.alpha_composite(sky.crop((0, 120, 1920, 1200)).resize((1920, 1080)), (x0, H * S - 1080)) if False else None
    scene = Image.open(os.path.join(ASSETS, "backgrounds", "bg_scene.png")).convert("RGBA")   # prévia: fundo novo repetido
    for x0 in range(0, W * S, scene.width):
        img.alpha_composite(scene, (x0, H * S - scene.height + 80))
    mats = {"#": 0, "D": 1, "C": 2, "M": 3}
    pk = {"-": 0, "~": 1, "=": 2}

    def tile(cx, cy):
        return atlas.crop((cx * T, cy * T, cx * T + T, cy * T + T))

    for name, px, py, z in props:
        p = Image.open(os.path.join(ASSETS, "props", name + ".png")).convert("RGBA")
        ox = int(px * S - p.width / 2)
        oy = int(py * S - p.height) + (6 if not name.startswith("stalactite") else 0)
        if name.startswith("stalactite"):
            oy = int(py * S)
        img.alpha_composite(p, (ox, oy)) if ox >= 0 else None
    for y in range(H):
        for x in range(W):
            c = g[y][x]
            if c in mats:
                m = mats[c]
                idx = (1 if not solid(x, y - 1) and (y - 1) >= 0 else 0) | (2 if not solid(x + 1, y) and x + 1 < W else 0) | \
                      (4 if not solid(x, y + 1) and y + 1 < H else 0) | (8 if not solid(x - 1, y) and x - 1 >= 0 else 0)
                if idx == 0:
                    v = h(x, y, m) % 4
                    t = tile(m * 4 + v - 1, 4) if v else tile(m * 4, 0)
                else:
                    t = tile(m * 4 + idx % 4, idx // 4)
                img.alpha_composite(t, (x * S, y * S))
            elif c in pk:
                hl = ch(x - 1, y) == c
                hr = ch(x + 1, y) == c
                img.alpha_composite(tile(pk[c] * 4 + (1 if hl else 0) + (2 if hr else 0), 5), (x * S, y * S))
            elif c in "^v":
                v = h(x, y, 9) % 3
                img.alpha_composite(tile(v if c == "^" else 3 + v, 6), (x * S, y * S))
            elif c == "r":
                p = Image.open(os.path.join(ASSETS, "props", "pickup_crystal.png")).convert("RGBA")
                img.alpha_composite(p, (x * S + 32 - p.width // 2, y * S + 32 - p.height // 2))
            elif c == "P":
                a = Image.open(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "player", "astro_idle_00.png")).convert("RGBA")
                a = a.resize((int(a.width * 0.667), int(a.height * 0.667)))
                img.alpha_composite(a, (x * S + 32 - a.width // 2, (y + 1) * S - 244 * 2 // 3 - 0 + 0 - 0)) if False else img.alpha_composite(a, (x * S + 32 - a.width // 2, (y + 1) * S - int(244 * 0.667)))
    return img


if __name__ == "__main__":
    ok = report()
    props = fit_props(HAND + scatter())
    write_gd(props)
    big = render(props)
    big.save("/home/claude/work/level_full.png")
    s = big.resize((big.width // 4, big.height // 4), Image.LANCZOS)
    s.save("/home/claude/work/level_small.png")
    print("layout ok" if ok else "ATENÇÃO: chegada inalcançável")
