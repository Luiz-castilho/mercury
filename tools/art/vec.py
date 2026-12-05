"""Mini-biblioteca de desenho "vetorial" (formas chapadas + gradientes) com antialias por supersampling."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 4  # fator de supersampling


def hexc(c, a=255):
    if isinstance(c, tuple):
        return c if len(c) == 4 else c + (a,)
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def mix(c1, c2, t):
    c1, c2 = hexc(c1), hexc(c2)
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def shade(c, f):
    """f>0 clareia, f<0 escurece."""
    c = hexc(c)
    if f >= 0:
        return mix(c, (255, 255, 255, c[3]), f)
    return mix(c, (0, 0, 0, c[3]), -f)


class Canvas:
    def __init__(self, w, h, bg=(0, 0, 0, 0), edge_fade=None):
        self.w, self.h = w, h
        self.edge_fade = (w > 100 or h > 100) if edge_fade is None else edge_fade
        self.im = Image.new("RGBA", (w * SS, h * SS), hexc(bg))

    def _pts(self, pts):
        return [(x * SS, y * SS) for x, y in pts]

    def poly(self, pts, fill, outline=None, width=0):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.polygon(self._pts(pts), fill=hexc(fill))
        self.im.alpha_composite(layer)
        if outline and width:
            self.line(list(pts) + [pts[0]], outline, width)

    def poly_grad(self, pts, c_top, c_bot, y0=None, y1=None, angle_x=0.0):
        """Polígono com gradiente vertical (c_top -> c_bot)."""
        ys = [p[1] for p in pts]
        y0 = min(ys) if y0 is None else y0
        y1 = max(ys) if y1 is None else y1
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon(self._pts(pts), fill=255)
        grad = vgrad(self.im.size, c_top, c_bot, y0 * SS, y1 * SS)
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        layer.paste(grad, (0, 0), mask)
        self.im.alpha_composite(layer)

    def line(self, pts, color, width, round_caps=True):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        p = self._pts(pts)
        d.line(p, fill=hexc(color), width=max(1, int(width * SS)), joint="curve")
        if round_caps:
            r = width * SS / 2
            for x, y in (p[0], p[-1]):
                d.ellipse((x - r, y - r, x + r, y + r), fill=hexc(color))
        self.im.alpha_composite(layer)

    def ellipse(self, cx, cy, rx, ry, fill, outline=None, width=0):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.ellipse(((cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS), fill=hexc(fill))
        self.im.alpha_composite(layer)
        if outline and width:
            pts = [(cx + rx * math.cos(t / 40 * 2 * math.pi), cy + ry * math.sin(t / 40 * 2 * math.pi)) for t in range(41)]
            self.line(pts, outline, width)

    def rect(self, x0, y0, x1, y1, fill, r=0):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        box = (x0 * SS, y0 * SS, x1 * SS - 1, y1 * SS - 1)
        if r > 0:
            d.rounded_rectangle(box, radius=r * SS, fill=hexc(fill))
        else:
            d.rectangle(box, fill=hexc(fill))
        self.im.alpha_composite(layer)

    def glow(self, cx, cy, radius, color, strength=1.0):
        """Brilho radial suave (aditivo-ish via alpha)."""
        n = int(radius * 2 * SS)
        yy, xx = np.mgrid[0:n, 0:n]
        d = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
        a = np.clip(1 - d, 0, 1) ** 2.2 * strength
        c = hexc(color)
        arr = np.zeros((n, n, 4), dtype=np.uint8)
        arr[..., 0], arr[..., 1], arr[..., 2] = c[0], c[1], c[2]
        arr[..., 3] = (a * c[3]).astype(np.uint8)
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        layer.paste(Image.fromarray(arr, "RGBA"), (int(cx * SS - n / 2), int(cy * SS - n / 2)))
        if self.edge_fade:                      # brilho some suavemente nas bordas: sem "caixa" visível
            fz = 26 * SS
            H, W = self.im.size[1], self.im.size[0]
            ex = np.minimum(np.arange(W), W - 1 - np.arange(W))[None, :]
            ey = np.minimum(np.arange(H), H - 1 - np.arange(H))[:, None]
            fade = np.clip(np.minimum(ex, ey) / fz, 0, 1)
            la = np.array(layer)
            la[..., 3] = (la[..., 3] * fade).astype(np.uint8)
            layer = Image.fromarray(la, "RGBA")
        self.im.alpha_composite(layer)

    def paste_clip(self, other_canvas):
        self.im.alpha_composite(other_canvas.im)

    def clip_to(self, mask_pts):
        """Apaga tudo fora do polígono (para detalhes dentro de uma forma)."""
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon(self._pts(mask_pts), fill=255)
        r, g, b, a = self.im.split()
        a = Image.fromarray((np.array(a).astype(np.uint16) * np.array(mask).astype(np.uint16) // 255).astype(np.uint8))
        self.im = Image.merge("RGBA", (r, g, b, a))

    def result(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def vgrad(size, c_top, c_bot, y0, y1):
    w, h = size
    t = np.clip((np.arange(h) - y0) / max(1, (y1 - y0)), 0, 1)[:, None]
    ct, cb = np.array(hexc(c_top), float), np.array(hexc(c_bot), float)
    arr = (ct[None, None, :] * (1 - t[..., None]) + cb[None, None, :] * t[..., None])
    arr = np.broadcast_to(arr, (h, w, 4)).astype(np.uint8)
    return Image.fromarray(np.ascontiguousarray(arr), "RGBA")


def smooth_noise_1d(n, seed, octaves=((1, 1.0), (2, 0.5), (4, 0.25), (8, 0.12))):
    """Ruído periódico (n amostras) -> garante emenda perfeita para repetir na horizontal."""
    rng = np.random.default_rng(seed)
    x = np.arange(n) / n * 2 * math.pi
    out = np.zeros(n)
    for k, amp in octaves:
        out += amp * np.sin(k * x + rng.uniform(0, 2 * math.pi))
    return out / sum(a for _, a in octaves)
