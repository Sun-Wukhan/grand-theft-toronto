"""Facade textures v3: softer, less 'bathroom tile'.
- thinner slab lines, closer to base colour
- per-column tint bands + occasional dark spandrel rows break repetition
- window brightness varies more; two seeded variants for glass & concrete
One tile = cols windows x rows floors (window ~3.2 m, floor ~3.1 m).
"""
import random
from PIL import Image, ImageDraw

W, H = 256, 384


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def jit(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def facade(path, seed, base_top, base_bot, frame, wins, cols, rows, parapet):
    rnd = random.Random(seed)
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        c = lerp(base_top, base_bot, y / H)
        for x in range(W):
            px[x, y] = c
    d = ImageDraw.Draw(img)
    cw, ch = W / cols, H / rows
    col_tint = [rnd.uniform(0.92, 1.08) for _ in range(cols)]
    dark_rows = set(rnd.sample(range(rows), k=max(1, rows // 6)))
    for r in range(rows):
        for ci in range(cols):
            x0, y0 = ci * cw + cw * 0.20, r * ch + ch * 0.22
            x1, y1 = ci * cw + cw * 0.80, r * ch + ch * 0.78
            win = rnd.choice(wins)
            f = col_tint[ci] * rnd.uniform(0.82, 1.15)
            if r in dark_rows:
                f *= 0.62
            d.rectangle([x0, y0, x1, y1], fill=jit(win, f))
    for r in range(rows + 1):  # slab lines: 1px, subtle
        y = int(r * ch)
        d.line([(0, y), (W, y)], fill=frame, width=1)
    d.rectangle([0, 0, W, 6], fill=parapet)
    # street grime: darken the bottom 14% (texture v=0 is the ground floor)
    for y in range(H - int(H * 0.14), H):
        f = 1.0 - 0.30 * (y - (H - H * 0.14)) / (H * 0.14)
        for x in range(W):
            px[x, y] = tuple(int(v * f) for v in px[x, y])
    img.save(path)
    print("wrote", path)


GLASS_WINS = [(186, 210, 228), (158, 188, 212), (134, 168, 198), (112, 144, 176), (84, 108, 132)]
facade("textures/glass_a.png", 11, (96, 116, 134), (78, 98, 116), (70, 88, 106),
       GLASS_WINS, cols=8, rows=13, parapet=(56, 70, 84))
facade("textures/glass_b.png", 23, (104, 122, 138), (84, 102, 118), (74, 92, 108),
       [(176, 200, 218), (150, 178, 202), (126, 156, 184), (104, 130, 158), (150, 168, 186)],
       cols=7, rows=12, parapet=(60, 74, 88))
CONC_WINS = [(96, 110, 118), (110, 122, 128), (82, 96, 104), (126, 136, 140)]
facade("textures/concrete_a.png", 31, (192, 183, 160), (170, 160, 136), (156, 146, 120),
       CONC_WINS, cols=7, rows=11, parapet=(126, 116, 94))
facade("textures/concrete_b.png", 47, (182, 174, 154), (160, 152, 130), (146, 138, 114),
       CONC_WINS, cols=6, rows=10, parapet=(118, 108, 88))
facade("textures/brick.png", 53, (150, 84, 58), (134, 72, 50), (120, 66, 46),
       [(204, 208, 198), (184, 190, 184), (158, 168, 162), (116, 124, 120)],
       cols=6, rows=9, parapet=(100, 54, 36))
facade("textures/low.png", 67, (204, 186, 154), (182, 162, 128), (168, 148, 112),
       [(104, 116, 124), (120, 130, 138), (88, 100, 108)],
       cols=5, rows=4, parapet=(134, 114, 84))
