"""Props de VÊNUS: reaproveita os desenhos de gen_props.py, recolore (metais -> carvão quente, cristais ciano -> enxofre,
violeta -> verde ácido) e aplica contorno grosso escuro (visual cartum). Saída: assets/environments/venus/props/"""
import os, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import gen_props as gp

FINAL = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "props")
os.makedirs(FINAL, exist_ok=True)
TMP = tempfile.mkdtemp()
gp.OUT = TMP
INK = np.array([29, 15, 20], np.uint8)


def tint(img):
    a = np.array(img)
    alpha = a[..., 3]
    hsv = np.array(Image.fromarray(a[..., :3], "RGB").convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    gray = s < 0.28
    h2, s2, v2 = h.copy(), s.copy(), v.copy()
    h2[gray] = 12; s2[gray] = 0.40; v2[gray] = v[gray] * 0.80
    cy = (~gray) & (h >= 165) & (h < 200); h2[cy] = 48
    bl = (~gray) & (h >= 200) & (h < 250); h2[bl] = 24
    vi = (~gray) & (h >= 250) & (h < 310); h2[vi] = 88
    out = np.stack([h2 * 255 / 360, s2 * 255, v2 * 255], -1).clip(0, 255).astype(np.uint8)
    rgb = np.array(Image.fromarray(out, "HSV").convert("RGB"))
    return np.dstack([rgb, alpha])


def outline(a, r=3):
    pad = r + 2
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    solid = a[..., 3] > 200
    ring = ndi.binary_dilation(solid, structure=ndi.generate_binary_structure(2, 2), iterations=r)
    base = np.zeros_like(a)
    base[ring] = np.append(INK, 255)
    base = Image.fromarray(base, "RGBA")
    base.alpha_composite(Image.fromarray(a, "RGBA"))
    return base


if __name__ == "__main__":
    gp.rock("rock_small", 84, 52, 1); gp.rock("rock_medium", 140, 92, 2); gp.rock("rock_large", 210, 140, 3, "#54464e")
    gp.crystal_cluster("crystal_cyan", 110, 140, "#5ee7ff", "#a56bff", 4)
    gp.crystal_cluster("crystal_violet", 130, 170, "#a56bff", "#5ee7ff", 5)
    gp.crystal_cluster("crystal_cyan_big", 170, 240, "#5ee7ff", "#7d8dff", 6)
    gp.lamp_post(); gp.antenna_mast(); gp.solar_panel()
    gp.crate("crate_a", 64, 64, 0); gp.crate("crate_b", 92, 76, 1)
    gp.radar_dish(); gp.hab_dome(); gp.pipe(); gp.rover_wreck(); gp.sign_arrow(); gp.lander(); gp.beacon(); gp.pickup()
    gp.stalactite("stalactite_rock", 120, 150, False); gp.stalactite("stalactite_crystal", 120, 150, True)
    gp.dust_mound()
    for f in os.listdir(TMP):
        img = Image.open(os.path.join(TMP, f)).convert("RGBA")
        a = np.array(img)
        if f != "pickup_crystal.png":
            a = tint(img)
        res = outline(a, 3)
        res.save(os.path.join(FINAL, f))
    print("props de vênus ok", len(os.listdir(FINAL)))
