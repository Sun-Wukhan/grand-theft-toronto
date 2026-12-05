"""Batch 4 (realism pass): finer greyer ground, CN Tower concrete, sky v5."""
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(29)

# ---------- ground v3: pavement-like, fine grain, faint large patches ----------
base = np.zeros((512, 512, 3), dtype=np.float32) + np.array([84, 83, 78])
base += rng.normal(0, 4, (512, 512, 1))
small = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).resize((128, 128))
patches = np.asarray(small.resize((512, 512), Image.BILINEAR), dtype=np.float32)
patches = (patches - patches.mean()) * 0.35
base += patches
for _ in range(5200):
    x, y = rng.integers(0, 512, 2)
    base[y, x] += rng.normal(0, 14)
for _ in range(240):  # faint cracks
    x, y = rng.integers(0, 512, 2)
    base[y, max(0, x - 3):x + 3] -= 7
Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save("textures/ground.png")
print("ground v3")

# ---------- CN Tower concrete: vertical panel lines + faint bands ----------
W, H = 256, 512
arr = np.zeros((H, W, 3), dtype=np.float32) + np.array([168, 164, 156])
arr += rng.normal(0, 3, (H, W, 1))
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
for x in range(0, W, 16):
    d.line([(x, 0), (x, H)], fill=(148, 144, 136), width=1)
for y in range(0, H, 64):
    d.line([(0, y), (W, y)], fill=(152, 148, 140), width=1)
img.save("textures/tower.png")
print("tower")

# ---------- sky v5: smaller, more numerous clouds, gentler bellies ----------
W, H = 2048, 1024
sky = np.zeros((H, W, 3), dtype=np.float32)
top = np.array([36, 80, 148], dtype=np.float32)
mid = np.array([100, 142, 196], dtype=np.float32)
hor = np.array([188, 208, 230], dtype=np.float32)
for y in range(H):
    t = y / H
    if t < 0.52:
        c = top + (mid - top) * (t / 0.52) ** 1.35
    else:
        c = mid + (hor - mid) * min(1.0, (t - 0.52) / 0.10)
        if t > 0.62:
            c = hor + (np.array([168, 172, 168], dtype=np.float32) - hor) * (t - 0.62) / 0.38
    sky[y, :, :] = c
img = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert("RGBA")
layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ld = ImageDraw.Draw(layer)
rnd = random.Random(17)


def cloud(cx, cy, s):
    for k in range(rnd.randint(6, 10)):
        ex = cx + rnd.uniform(-0.5, 0.5) * s
        ey = cy + rnd.uniform(-6, 8)
        ew, eh = rnd.uniform(0.20, 0.40) * s, rnd.uniform(9, 18)
        ld.ellipse([ex - ew, ey - eh * 0.3, ex + ew, ey + eh], fill=(182, 194, 212, 200))
    for k in range(rnd.randint(6, 10)):
        ex = cx + rnd.uniform(-0.5, 0.5) * s
        ey = cy + rnd.uniform(-12, 0)
        ew, eh = rnd.uniform(0.20, 0.40) * s, rnd.uniform(9, 18)
        ld.ellipse([ex - ew, ey - eh, ex + ew, ey + eh * 0.5], fill=(250, 251, 253, 235))


for _ in range(70):
    cloud(rnd.uniform(0, W), rnd.gauss(H * 0.475, H * 0.012), rnd.uniform(80, 190))
for _ in range(110):
    cloud(rnd.uniform(0, W), rnd.gauss(H * 0.40, H * 0.08), rnd.uniform(60, 170))
layer = layer.filter(ImageFilter.GaussianBlur(radius=3))
for dx in (-W, 0, W):
    img.alpha_composite(layer, (dx, 0))
img.convert("RGB").save("textures/sky.png")
print("sky v5")
