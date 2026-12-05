"""Batch 5: weathered CN Tower concrete, asphalt road texture, pavement ground."""
import numpy as np
from PIL import Image, ImageDraw

rng = np.random.default_rng(37)

# ---------- CN Tower v2: darker, weathered, real panel contrast ----------
W, H = 256, 512
arr = np.zeros((H, W, 3), dtype=np.float32) + np.array([128, 123, 114])
arr += rng.normal(0, 3.5, (H, W, 1))
# weather streaks running down
for _ in range(46):
    x = rng.integers(0, W)
    y0 = rng.integers(0, H // 2)
    ln = rng.integers(40, 200)
    arr[y0:min(H, y0 + ln), x] -= rng.uniform(6, 14)
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
for x in range(0, W, 16):
    d.line([(x, 0), (x, H)], fill=(104, 100, 93), width=1)
for y in range(0, H, 64):
    d.line([(0, y), (W, y)], fill=(108, 104, 97), width=2)
img.save("textures/tower.png")
print("tower v2")

# ---------- road: asphalt + worn centre dashes (tile = 12 m long) ----------
RW, RH = 128, 256  # u across, v along
arr = np.zeros((RH, RW, 3), dtype=np.float32) + np.array([56, 56, 58])
arr += rng.normal(0, 5, (RH, RW, 1))
for _ in range(2600):
    x, y = rng.integers(0, RW), rng.integers(0, RH)
    arr[y, x] += rng.normal(0, 16)
# wheel-track darkening
for xc in (RW * 0.28, RW * 0.72):
    arr[:, int(xc) - 9:int(xc) + 9] -= 6
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
# edge lines
d.line([(5, 0), (5, RH)], fill=(168, 168, 164), width=2)
d.line([(RW - 6, 0), (RW - 6, RH)], fill=(168, 168, 164), width=2)
# centre dashes: two per tile, worn pale yellow
for y0 in (18, RH // 2 + 18):
    d.rectangle([RW // 2 - 2, y0, RW // 2 + 2, y0 + 74], fill=(186, 164, 104))
img.save("textures/road.png")
print("road")

# ---------- ground v4: cool neutral pavement, slab grid, no warm patches ----------
S = 512
arr = np.zeros((S, S, 3), dtype=np.float32) + np.array([88, 88, 86])
arr += rng.normal(0, 3.5, (S, S, 1))
small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).resize((96, 96))
patches = np.asarray(small.resize((S, S), Image.BILINEAR), dtype=np.float32)
arr += (patches - patches.mean()) * 0.22
for _ in range(6000):
    x, y = rng.integers(0, S, 2)
    arr[y, x] += rng.normal(0, 11)
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
for i in range(0, S, 64):  # concrete slab joints
    d.line([(i, 0), (i, S)], fill=(74, 74, 72), width=1)
    d.line([(0, i), (S, i)], fill=(74, 74, 72), width=1)
img.save("textures/ground.png")
print("ground v4")
