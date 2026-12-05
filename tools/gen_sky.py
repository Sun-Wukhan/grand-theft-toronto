"""Sky panorama: soft cloud masses (v13 recipe, slightly more definition)."""
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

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
rnd = random.Random(13)


def cloud(cx, cy, s):
    for k in range(rnd.randint(5, 8)):
        ex = cx + rnd.uniform(-0.5, 0.5) * s
        ey = cy + rnd.uniform(-8, 10)
        ew, eh = rnd.uniform(0.22, 0.45) * s, rnd.uniform(14, 26)
        ld.ellipse([ex - ew, ey - eh * 0.4, ex + ew, ey + eh], fill=(172, 186, 206, 215))
    for k in range(rnd.randint(5, 8)):
        ex = cx + rnd.uniform(-0.5, 0.5) * s
        ey = cy + rnd.uniform(-16, 2)
        ew, eh = rnd.uniform(0.22, 0.45) * s, rnd.uniform(14, 26)
        ld.ellipse([ex - ew, ey - eh, ex + ew, ey + eh * 0.5], fill=(252, 253, 255, 240))


for _ in range(46):
    cloud(rnd.uniform(0, W), rnd.gauss(H * 0.475, H * 0.012), rnd.uniform(150, 330))
for _ in range(60):
    cloud(rnd.uniform(0, W), rnd.gauss(H * 0.40, H * 0.07), rnd.uniform(120, 300))
layer = layer.filter(ImageFilter.GaussianBlur(radius=5))
for dx in (-W, 0, W):
    img.alpha_composite(layer, (dx, 0))
img.convert("RGB").save("textures/sky.png")
print("sky soft-mass")
