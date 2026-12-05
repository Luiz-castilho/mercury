"""Bloco de ancoragem do gancho (placa de carbeto com anel dourado brilhante)."""
import os, math
from vec import Canvas, shade
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "environments", "venus", "props", "grapple_anchor.png")
INK = "#1d0f14"
c = Canvas(96, 96, edge_fade=False)
c.glow(48, 48, 46, (255, 190, 70, 150), 0.9)
c.rect(14, 14, 82, 82, INK, r=12)
c.rect(18, 18, 78, 78, "#4d5560", r=9)
c.rect(18, 18, 78, 30, "#7b8592", r=9)
c.rect(18, 66, 78, 78, "#343a43", r=9)
for (x, y) in ((24, 24), (72, 24), (24, 72), (72, 72)):
    c.ellipse(x, y, 3, 3, "#2a2f37"); c.ellipse(x - 0.8, y - 0.8, 1.2, 1.2, "#aab4c0")
ring = [(48 + 20 * math.cos(t / 40 * 2 * math.pi), 48 + 20 * math.sin(t / 40 * 2 * math.pi)) for t in range(41)]
c.line(ring, INK, 14); c.line(ring, "#e0b04a", 9); c.line(ring, "#ffe08a", 3)
c.ellipse(48, 48, 8, 8, "#ff9a2e", INK, 2)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
c.result().save(OUT)
print("ok")
