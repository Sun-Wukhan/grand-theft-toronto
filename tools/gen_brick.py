"""Brick facade (v5) + normal. Self-contained: gen_textures.py's brick is stale."""
import random
import numpy as np
from PIL import Image, ImageDraw

rng = np.random.default_rng(53)
BW, BH = 640, 768
base_top, base_bot = (146, 84, 56), (126, 70, 48)
arr = np.zeros((BH, BW, 3), dtype=np.float32)
for y in range(BH):
    arr[y, :, :] = np.array(base_top) + (np.array(base_bot) - np.array(base_top)) * (y / BH)
arr += rng.normal(0, 4, (BH, BW, 1))
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
for y in range(0, BH, 6):
    d.line([(0, y), (BW, y)], fill=(112, 60, 42), width=1)
for y in range(0, BH, 6):
    off = 16 if (y // 6) % 2 else 0
    for x in range(off, BW, 32):
        d.line([(x, y), (x, y + 6)], fill=(114, 62, 44), width=1)
cols, rows = 10, 9
cw, ch = BW / cols, BH / rows
rnd = random.Random(53)
col_tint = [rnd.uniform(0.93, 1.07) for _ in range(cols)]
wins = [(172, 176, 166), (154, 160, 152), (130, 138, 132), (98, 106, 102)]
for r in range(rows):
    for ci in range(cols):
        ww = cw * rnd.uniform(0.42, 0.54)
        hh = ch * rnd.uniform(0.46, 0.58)
        x0 = ci * cw + (cw - ww) / 2
        y0 = r * ch + (ch - hh) / 2
        win = rnd.choice(wins)
        f = col_tint[ci] * rnd.uniform(0.85, 1.08)
        win = tuple(max(0, min(255, int(v * f))) for v in win)
        d.rectangle([x0, y0, x0 + ww, y0 + hh], fill=win)
grime = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
gd = ImageDraw.Draw(grime)
for i in range(60):
    gd.line([(0, BH - i), (BW, BH - i)], fill=(40, 26, 18, int(90 * (1 - i / 60))))
img = Image.alpha_composite(img.convert("RGBA"), grime).convert("RGB")
img.save("textures/brick.png")

lum = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
hgt = 1.0 - lum
gx = np.zeros_like(hgt); gy = np.zeros_like(hgt)
gx[:, 1:-1] = (hgt[:, 2:] - hgt[:, :-2]) / 2
gy[1:-1, :] = (hgt[2:, :] - hgt[:-2, :]) / 2
nx, ny, nz = -gx, gy, np.ones_like(hgt)
ln = np.sqrt(nx**2 + ny**2 + nz**2)
Image.fromarray((np.stack([nx / ln * .5 + .5, ny / ln * .5 + .5, nz / ln * .5 + .5], -1) * 255).astype(np.uint8)).save("textures/brick_n.png")
print("brick v5 restored")
