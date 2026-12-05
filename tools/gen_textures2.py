"""Second texture batch: facade normal maps, ground, clouds, water normals."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(7)


def normal_from_height(h: np.ndarray, strength: float = 2.0) -> Image.Image:
    gx = np.zeros_like(h)
    gy = np.zeros_like(h)
    gx[:, 1:-1] = (h[:, 2:] - h[:, :-2]) / 2.0
    gy[1:-1, :] = (h[2:, :] - h[:-2, :]) / 2.0
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(h)
    ln = np.sqrt(nx**2 + ny**2 + nz**2)
    rgb = np.stack([(nx / ln * 0.5 + 0.5), (ny / ln * 0.5 + 0.5), (nz / ln * 0.5 + 0.5)], -1)
    return Image.fromarray((rgb * 255).astype(np.uint8))


# facade normal maps: windows recessed (dark in facade = low height)
for name in ["glass_a", "glass_b", "concrete_a", "concrete_b", "brick", "low"]:
    img = Image.open(f"textures/{name}.png").convert("L")
    h = np.asarray(img, dtype=np.float32) / 255.0
    h = 1.0 - h  # bright wall high, dark window low... windows are mid-bright; invert so frames/walls stand proud
    normal_from_height(h, strength=1.0).save(f"textures/{name}_n.png")
    print("normal", name)

# water normal map from smooth random height (tileable via mirrored blobs)
base = rng.random((64, 64)).astype(np.float32)
big = np.asarray(Image.fromarray((base * 255).astype(np.uint8)).resize((256, 256), Image.BICUBIC), dtype=np.float32) / 255.0
normal_from_height(big, strength=1.2).save("textures/water_n.png")
print("water normal")

# ground: asphalt/concrete with patchiness
g = (np.ones((512, 512, 3)) * np.array([54, 53, 49])).astype(np.float32)
g += rng.normal(0, 6, (512, 512, 1))
for _ in range(260):  # patches
    x, y = rng.integers(0, 512, 2)
    r = rng.integers(12, 70)
    shade = rng.normal(0, 7)
    yy, xx = np.mgrid[0:512, 0:512]
    mask = (xx - x) ** 2 + (yy - y) ** 2 < r * r
    g[mask] += shade
for _ in range(4000):  # speckle
    x, y = rng.integers(0, 512, 2)
    g[y, x] += rng.normal(0, 13)
Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).save("textures/ground.png")
print("ground")

# clouds: soft billboard puffs on transparency
cw, chh = 1024, 512
cloud = Image.new("RGBA", (cw, chh), (0, 0, 0, 0))
for _ in range(46):
    cx, cy = rng.integers(60, cw - 60), rng.integers(60, chh - 60)
    rw, rh = rng.integers(50, 150), rng.integers(22, 55)
    puff = Image.new("RGBA", (rw * 2, rh * 2), (0, 0, 0, 0))
    pd = ImageDraw.Draw(puff)
    pd.ellipse([0, 0, rw * 2, rh * 2], fill=(255, 255, 255, int(rng.integers(90, 170))))
    puff = puff.filter(ImageFilter.GaussianBlur(radius=min(rw, rh) * 0.45))
    cloud.alpha_composite(puff, (int(cx - rw), int(cy - rh)))
cloud.save("textures/clouds.png")
print("clouds")
