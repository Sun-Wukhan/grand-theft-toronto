"""Batch 3: cloudy sky panorama, roof speckle, brick v4 (hi-res, varied)."""
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(19)

# ---------- sky panorama (equirect 2048x1024) ----------
W, H = 2048, 1024
sky = np.zeros((H, W, 3), dtype=np.float32)
top = np.array([58, 102, 168], dtype=np.float32)
mid = np.array([116, 156, 205], dtype=np.float32)
hor = np.array([196, 216, 235], dtype=np.float32)
for y in range(H):
    t = y / H  # 0 top ... 1 bottom; horizon ~0.52
    if t < 0.52:
        c = top + (mid - top) * (t / 0.52) ** 1.4
    else:
        c = mid + (hor - mid) * min(1.0, (t - 0.52) / 0.10)
        if t > 0.62:
            c = hor + (np.array([168, 172, 168], dtype=np.float32) - hor) * (t - 0.62) / 0.38
    sky[y, :, :] = c
img = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8))
# clouds: soft puffs, denser in upper-middle band, wrapped horizontally
cloud_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
rnd = random.Random(5)
for _ in range(240):
    cx = rnd.uniform(0, W)
    cy = rnd.gauss(H * 0.30, H * 0.13)
    if cy < 20 or cy > H * 0.55:
        continue
    rw, rh = rnd.uniform(60, 240), rnd.uniform(14, 42)
    puff = Image.new("RGBA", (int(rw * 2), int(rh * 2)), (0, 0, 0, 0))
    pd = ImageDraw.Draw(puff)
    pd.ellipse([0, 0, rw * 2, rh * 2], fill=(255, 255, 255, rnd.randint(70, 150)))
    # darker belly
    pd.ellipse([rw * 0.2, rh * 0.9, rw * 1.8, rh * 1.9], fill=(198, 208, 222, 60))
    puff = puff.filter(ImageFilter.GaussianBlur(radius=rh * 0.5))
    for dx in (-W, 0, W):
        cloud_layer.alpha_composite(puff, (int(cx - rw + dx), int(cy - rh)))
img = Image.alpha_composite(img.convert("RGBA"), cloud_layer).convert("RGB")
img.save("textures/sky.png")
print("sky")

# ---------- roof speckle ----------
g = (np.ones((256, 256, 3)) * np.array([128, 126, 120])).astype(np.float32)
g += rng.normal(0, 10, (256, 256, 1))
for _ in range(1600):
    x, y = rng.integers(0, 256, 2)
    g[y, x] += rng.normal(0, 30)
for _ in range(26):  # stains / patches
    x, y = rng.integers(0, 256, 2)
    r = rng.integers(10, 44)
    yy, xx = np.mgrid[0:256, 0:256]
    m = (xx - x) ** 2 + (yy - y) ** 2 < r * r
    g[m] += rng.normal(-16, 6)
Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).save("textures/roof.png")
print("roof")

# ---------- brick v4: 512x768, brick courses + varied windows + grime ----------
BW, BH = 512, 768
base_top, base_bot = (158, 94, 64), (138, 78, 54)
arr = np.zeros((BH, BW, 3), dtype=np.float32)
for y in range(BH):
    t = y / BH
    arr[y, :, :] = np.array(base_top) + (np.array(base_bot) - np.array(base_top)) * t
arr += rng.normal(0, 5, (BH, BW, 1))
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
# brick courses: faint horizontal lines every 6 px, offset vertical ticks
for y in range(0, BH, 6):
    d.line([(0, y), (BW, y)], fill=(120, 66, 46), width=1)
for y in range(0, BH, 6):
    off = 16 if (y // 6) % 2 else 0
    for x in range(off, BW, 32):
        d.line([(x, y), (x, y + 6)], fill=(122, 68, 48), width=1)
cols, rows = 6, 9
cw, ch = BW / cols, BH / rows
rnd = random.Random(53)
col_tint = [rnd.uniform(0.93, 1.07) for _ in range(cols)]
wins = [(196, 200, 190), (178, 184, 176), (152, 160, 154), (110, 118, 114)]
for r in range(rows):
    for ci in range(cols):
        ww = cw * rnd.uniform(0.44, 0.58)
        hh = ch * rnd.uniform(0.48, 0.60)
        x0 = ci * cw + (cw - ww) / 2
        y0 = r * ch + (ch - hh) / 2
        win = rnd.choice(wins)
        f = col_tint[ci] * rnd.uniform(0.85, 1.1)
        win = tuple(max(0, min(255, int(v * f))) for v in win)
        d.rectangle([x0, y0, x0 + ww, y0 + hh], fill=win)
        d.rectangle([x0, y0, x0 + ww, y0 + 3], fill=tuple(min(255, int(v * 1.18)) for v in win))
# grime at the base
grime = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
gd = ImageDraw.Draw(grime)
for i in range(60):
    y = BH - i
    gd.line([(0, y), (BW, y)], fill=(40, 26, 18, int(90 * (1 - i / 60))))
img = Image.alpha_composite(img.convert("RGBA"), grime).convert("RGB")
img.save("textures/brick.png")
print("brick v4")

# brick normal from luminance
lum = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
hgt = 1.0 - lum
gx = np.zeros_like(hgt); gy = np.zeros_like(hgt)
gx[:, 1:-1] = (hgt[:, 2:] - hgt[:, :-2]) / 2
gy[1:-1, :] = (hgt[2:, :] - hgt[:-2, :]) / 2
nx, ny, nz = -gx * 1.0, gy * 1.0, np.ones_like(hgt)
ln = np.sqrt(nx**2 + ny**2 + nz**2)
rgb = np.stack([nx / ln * .5 + .5, ny / ln * .5 + .5, nz / ln * .5 + .5], -1)
Image.fromarray((rgb * 255).astype(np.uint8)).save("textures/brick_n.png")
print("brick normal")
