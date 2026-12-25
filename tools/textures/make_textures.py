#!/usr/bin/env python3
"""Eldoria 0.2.4 - procedural tileable textures (original artwork, no external images).

Generates five lightweight 512x512 RGB textures into assets/textures/:
    grass_024.png, stone_024.png, wood_024.png, leaves_024.png, dirt_path_024.png

Palette: moss green, amber, aurora cyan accents, clay brown.

Tileability is guaranteed by construction, not by post-fixing:
  * All noise is periodic value noise: the random lattice is sampled with
    indices taken modulo the lattice size, so every octave (and therefore
    every fBm sum built from them) repeats exactly every SIZE pixels in
    both axes. Sine grain uses an integer number of cycles per tile.
  * Every drawn element (grass blades, leaves, pebbles, cracks, knots) is
    drawn at all 9 offsets (-SIZE, 0, +SIZE) in x and y, so anything that
    crosses an edge re-enters on the opposite side.
  * Block/plank seams use a symmetric distance-to-edge, so both sides of
    the tile boundary carry the same mortar/seam shading.

After saving, each texture is checked numerically: the mean absolute
difference between the left/right edge columns (and top/bottom rows) is
printed next to the mean difference between ordinary adjacent columns.
For a seamless tile the edge difference is the same order of magnitude as
an interior step (the edge columns are neighbours once tiled, they are
not supposed to be identical).

Determinism: fixed seeds; lattice values and drawn elements come from
random.Random (Mersenne Twister, stable across Python versions). NumPy is
only used for array math. Re-running produces byte-identical PNGs.

Requirements: Pillow, NumPy.
Usage: python3 tools/textures/make_textures.py
"""

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SIZE = 512
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "textures"

# Fixed seed per texture (change a seed -> different but still tileable art).
SEEDS = {
    "grass_024": 0xE1D001,
    "stone_024": 0xE1D002,
    "wood_024": 0xE1D003,
    "leaves_024": 0xE1D004,
    "dirt_path_024": 0xE1D005,
}

# Eldoria palette anchors.
MOSS_DARK = (38, 74, 28)
MOSS = (72, 122, 38)
GRASS_LIGHT = (156, 184, 72)
AMBER = (178, 142, 72)
AURORA = (86, 168, 150)
CLAY_DARK = (74, 44, 26)
CLAY = (150, 96, 52)


# --------------------------------------------------------------------------
# Periodic noise / colour helpers
# --------------------------------------------------------------------------

def value_noise(rng, cells_x, cells_y=None):
    """One octave of periodic value noise, shape (SIZE, SIZE), values 0..1.

    Lattice indices wrap modulo the lattice size, so the field is exactly
    periodic with period SIZE in both axes.
    """
    cells_y = cells_x if cells_y is None else cells_y
    lattice = np.array(
        [rng.random() for _ in range(cells_x * cells_y)], dtype=np.float64
    ).reshape(cells_y, cells_x)

    def axis(cells):
        pos = np.arange(SIZE, dtype=np.float64) / SIZE * cells
        i0 = np.floor(pos).astype(int)
        frac = pos - i0
        smooth = frac * frac * (3.0 - 2.0 * frac)  # smoothstep
        return i0 % cells, (i0 + 1) % cells, smooth

    x0, x1, tx = axis(cells_x)
    y0, y1, ty = axis(cells_y)
    tx = tx[None, :]
    ty = ty[:, None]
    top = lattice[y0[:, None], x0[None, :]] * (1 - tx) + lattice[y0[:, None], x1[None, :]] * tx
    bottom = lattice[y1[:, None], x0[None, :]] * (1 - tx) + lattice[y1[:, None], x1[None, :]] * tx
    return top * (1 - ty) + bottom * ty


def fbm(rng, octaves):
    """Weighted sum of periodic octaves. octaves = [(cells_x, cells_y, weight)]."""
    total = sum(w for _, _, w in octaves)
    field = np.zeros((SIZE, SIZE), dtype=np.float64)
    for cells_x, cells_y, weight in octaves:
        field += value_noise(rng, cells_x, cells_y) * (weight / total)
    return field


def palette(t, stops):
    """Map field t (0..1) through colour stops [(pos, (r, g, b)), ...] -> float RGB array."""
    t = np.clip(t, 0.0, 1.0)
    pos = [s[0] for s in stops]
    return np.stack(
        [np.interp(t, pos, [s[1][c] for s in stops]) for c in range(3)], axis=-1
    )


def blend(rgb, colour, mask):
    """Blend float RGB array toward a flat colour by mask (0..1, SIZE x SIZE)."""
    target = np.array(colour, dtype=np.float64)
    return rgb * (1.0 - mask[..., None]) + target * mask[..., None]


def smoothstep(field, lo, hi):
    t = np.clip((field - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def to_image(rgb):
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def draw_wrapped(img, draw_one):
    """Call draw_one(draw, dx, dy) at all 9 tile offsets so elements wrap."""
    draw = ImageDraw.Draw(img, "RGBA")
    for dy in (-SIZE, 0, SIZE):
        for dx in (-SIZE, 0, SIZE):
            draw_one(draw, dx, dy)
    return img


# --------------------------------------------------------------------------
# Textures
# --------------------------------------------------------------------------

def make_grass(rng):
    patch = fbm(rng, [(4, 4, 0.45), (8, 8, 0.30), (16, 16, 0.17), (32, 32, 0.08)])
    detail = fbm(rng, [(64, 64, 0.6), (128, 128, 0.4)])
    t = patch * 0.78 + detail * 0.34 - 0.06
    rgb = palette(t, [
        (0.00, (34, 66, 26)),    # deep moss shadow
        (0.35, MOSS_DARK),
        (0.58, MOSS),
        (0.80, (113, 158, 41)),  # matches the old grass mean tone
        (1.00, GRASS_LIGHT),
    ])
    # Dry amber patches.
    dry = smoothstep(fbm(rng, [(6, 6, 0.7), (12, 12, 0.3)]), 0.66, 0.88) * 0.38
    rgb = blend(rgb, AMBER, dry)
    img = to_image(rgb)

    blade_colours = [(46, 92, 32), (72, 122, 38), (96, 150, 48),
                     (128, 176, 62), (160, 190, 80), (150, 140, 70)]
    blades = []
    for _ in range(2600):
        blades.append((rng.uniform(0, SIZE), rng.uniform(0, SIZE),
                       rng.uniform(6, 13), rng.uniform(-3.5, 3.5),
                       rng.choice(blade_colours)))
    dots = []
    for _ in range(110):  # tiny pale/amber flowers, a few aurora-cyan sparks
        colour = rng.choice([(232, 214, 150), (214, 170, 84), (240, 236, 210),
                             (232, 214, 150), (150, 220, 205)])
        dots.append((rng.uniform(0, SIZE), rng.uniform(0, SIZE),
                     rng.uniform(1.0, 2.2), colour))

    def draw_one(draw, dx, dy):
        for x, y, length, lean, colour in blades:
            draw.line([x + dx, y + dy, x + lean + dx, y - length + dy],
                      fill=colour + (255,), width=1)
        for x, y, r, colour in dots:
            draw.ellipse([x - r + dx, y - r + dy, x + r + dx, y + r + dy],
                         fill=colour + (255,))

    return draw_wrapped(img, draw_one)


def make_stone(rng):
    rows, cols, row_h, col_w = 8, 4, SIZE // 8, SIZE // 4
    block_shade = np.array([[rng.random() for _ in range(cols)] for _ in range(rows)])
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    row = yy // row_h
    offset = (row % 2) * (col_w // 2)          # running-bond offset, wraps by construction
    col = ((xx + offset) // col_w) % cols
    lx = (xx + offset) % col_w
    ly = yy % row_h
    edge = np.minimum(np.minimum(lx, col_w - 1 - lx), np.minimum(ly, row_h - 1 - ly))

    grain = fbm(rng, [(16, 16, 0.35), (48, 48, 0.40), (128, 128, 0.25)])
    t = 0.30 + block_shade[row, col] * 0.38 + (grain - 0.5) * 0.42
    rgb = palette(t, [
        (0.00, (60, 64, 70)),
        (0.40, (96, 100, 106)),
        (0.70, (124, 128, 133)),  # near the old stone mean (111, 114, 119)
        (1.00, (160, 162, 158)),
    ])
    # Mortar (dark, symmetric at the tile border) + soft bevel next to it.
    rgb = blend(rgb, (48, 50, 54), (edge < 3).astype(np.float64) * 0.85)
    rgb = blend(rgb, (70, 73, 78), ((edge >= 3) & (edge < 6)).astype(np.float64) * 0.35)
    # Moss creeping over some blocks, faint aurora tint in the cool shadows.
    moss = smoothstep(fbm(rng, [(5, 5, 0.7), (11, 11, 0.3)]), 0.62, 0.90) * 0.30
    rgb = blend(rgb, (74, 102, 56), moss)
    cool = smoothstep(fbm(rng, [(3, 3, 1.0)]), 0.60, 0.95) * 0.10
    rgb = blend(rgb, AURORA, cool)
    img = to_image(rgb)

    cracks = []
    for _ in range(14):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        angle = rng.uniform(0, 2 * math.pi)
        points = [(x, y)]
        for _ in range(rng.randint(5, 9)):
            angle += rng.uniform(-0.7, 0.7)
            step = rng.uniform(7, 16)
            x += math.cos(angle) * step
            y += math.sin(angle) * step
            points.append((x, y))
        cracks.append(points)

    def draw_one(draw, dx, dy):
        for points in cracks:
            draw.line([(x + dx, y + dy) for x, y in points],
                      fill=(50, 52, 56, 200), width=1)

    return draw_wrapped(img, draw_one)


def make_wood(rng):
    planks, plank_w = 4, SIZE // 4
    plank_shade = np.array([rng.random() for _ in range(planks)])
    plank_phase = np.array([rng.random() for _ in range(planks)])
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    plank = xx // plank_w
    lx = xx % plank_w
    edge = np.minimum(lx, plank_w - 1 - lx)

    # Vertical grain: integer cycles across the tile (36) warped by periodic
    # noise, so the sine pattern itself tiles. Per-plank phase jumps only at
    # the (dark) plank seams, including the seam on the tile border.
    warp = fbm(rng, [(8, 2, 0.6), (16, 4, 0.4)])
    grain = 0.5 + 0.5 * np.sin(
        2 * math.pi * (xx / SIZE * 36 + (warp - 0.5) * 1.7 + plank_phase[plank])
    )
    grain = grain ** 1.4
    streaks = fbm(rng, [(96, 3, 0.55), (48, 6, 0.45)])  # elongated vertically
    t = (0.18 + grain * 0.42 + (streaks - 0.5) * 0.38
         + plank_shade[plank] * 0.20)
    rgb = palette(t, [
        (0.00, CLAY_DARK),
        (0.38, (110, 68, 40)),   # near the old wood mean (122, 71, 35)
        (0.68, (142, 92, 54)),
        (1.00, (178, 124, 76)),  # amber-lit grain crests
    ])
    rgb = blend(rgb, (52, 32, 20), (edge < 2).astype(np.float64) * 0.9)   # seam
    rgb = blend(rgb, (88, 54, 32), ((edge >= 2) & (edge < 5)).astype(np.float64) * 0.4)
    img = to_image(rgb)

    knots = [(rng.uniform(0, SIZE), rng.uniform(0, SIZE),
              rng.uniform(6, 10), rng.uniform(11, 17)) for _ in range(5)]

    def draw_one(draw, dx, dy):
        for x, y, rx, ry in knots:
            for i, colour in enumerate([(64, 38, 24), (96, 58, 34), (58, 34, 22)]):
                s = 1.0 - i * 0.30
                draw.ellipse([x - rx * s + dx, y - ry * s + dy,
                              x + rx * s + dx, y + ry * s + dy],
                             outline=colour + (255,), width=2)
            draw.ellipse([x - 2 + dx, y - 3 + dy, x + 2 + dx, y + 3 + dy],
                         fill=(48, 28, 18, 255))

    return draw_wrapped(img, draw_one)


def make_leaves(rng):
    patch = fbm(rng, [(4, 4, 0.5), (9, 9, 0.3), (20, 20, 0.2)])
    detail = fbm(rng, [(64, 64, 0.6), (128, 128, 0.4)])
    t = patch * 0.8 + detail * 0.3 - 0.08
    rgb = palette(t, [
        (0.00, (20, 42, 22)),
        (0.40, (34, 70, 32)),
        (0.72, (56, 100, 42)),
        (1.00, (92, 140, 62)),
    ])
    img = to_image(rgb)

    shadows = [(rng.uniform(0, SIZE), rng.uniform(0, SIZE), rng.uniform(16, 34))
               for _ in range(200)]
    leaf_colours = ([(30, 64, 30)] * 4 + [(44, 88, 38)] * 6 + [(62, 116, 48)] * 6
                    + [(88, 146, 64)] * 3 + [(122, 172, 80)] * 2
                    + [(158, 118, 58)] + [(70, 140, 128)])  # rare amber / aurora leaves
    leaves = []
    for _ in range(1100):
        leaves.append((rng.uniform(0, SIZE), rng.uniform(0, SIZE),
                       rng.uniform(0, 2 * math.pi), rng.uniform(14, 27),
                       rng.uniform(5.5, 9.5), rng.choice(leaf_colours)))

    def draw_one(draw, dx, dy):
        for x, y, r in shadows:
            draw.ellipse([x - r + dx, y - r * 0.8 + dy, x + r + dx, y + r * 0.8 + dy],
                         fill=(16, 34, 18, 70))
        for x, y, angle, length, width, colour in leaves:
            ca, sa = math.cos(angle), math.sin(angle)
            tip = (x + ca * length / 2 + dx, y + sa * length / 2 + dy)
            base = (x - ca * length / 2 + dx, y - sa * length / 2 + dy)
            side_a = (x - sa * width / 2 + dx, y + ca * width / 2 + dy)
            side_b = (x + sa * width / 2 + dx, y - ca * width / 2 + dy)
            draw.polygon([tip, side_a, base, side_b], fill=colour + (255,))
            vein = tuple(min(255, c + 34) for c in colour)
            draw.line([base, tip], fill=vein + (160,), width=1)

    return draw_wrapped(img, draw_one)


def make_dirt_path(rng):
    patch = fbm(rng, [(4, 4, 0.45), (9, 9, 0.30), (20, 20, 0.25)])
    detail = fbm(rng, [(64, 64, 0.55), (128, 128, 0.45)])
    t = patch * 0.78 + detail * 0.36 - 0.07
    rgb = palette(t, [
        (0.00, (100, 72, 46)),   # clay brown
        (0.38, (140, 108, 72)),
        (0.70, (174, 142, 102)),  # beige path
        (1.00, (206, 178, 136)),
    ])
    damp = smoothstep(fbm(rng, [(5, 5, 0.7), (11, 11, 0.3)]), 0.64, 0.92) * 0.35
    rgb = blend(rgb, (92, 64, 42), damp)
    moss = smoothstep(fbm(rng, [(7, 7, 0.6), (15, 15, 0.4)]), 0.72, 0.95) * 0.28
    rgb = blend(rgb, MOSS, moss)
    img = to_image(rgb)

    pebble_colours = [(156, 140, 118), (136, 120, 100), (172, 154, 126),
                      (120, 108, 92), (186, 168, 140)]
    pebbles = [(rng.uniform(0, SIZE), rng.uniform(0, SIZE),
                rng.uniform(3, 9), rng.uniform(2, 6), rng.choice(pebble_colours))
               for _ in range(190)]
    speckles = [(rng.uniform(0, SIZE), rng.uniform(0, SIZE),
                 rng.choice([(88, 62, 40), (196, 168, 128), (120, 92, 60)]))
                for _ in range(1500)]
    cracks = []
    for _ in range(8):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        angle = rng.uniform(0, 2 * math.pi)
        points = [(x, y)]
        for _ in range(rng.randint(4, 7)):
            angle += rng.uniform(-0.9, 0.9)
            x += math.cos(angle) * rng.uniform(6, 13)
            y += math.sin(angle) * rng.uniform(6, 13)
            points.append((x, y))
        cracks.append(points)

    def draw_one(draw, dx, dy):
        for x, y, colour in speckles:
            draw.point((x + dx, y + dy), fill=colour + (255,))
        for points in cracks:
            draw.line([(x + dx, y + dy) for x, y in points],
                      fill=(84, 58, 38, 180), width=1)
        for x, y, rx, ry, colour in pebbles:
            draw.ellipse([x - rx + 1 + dx, y - ry + 2 + dy,
                          x + rx + 1 + dx, y + ry + 2 + dy],
                         fill=(78, 56, 38, 140))                    # shadow
            draw.ellipse([x - rx + dx, y - ry + dy, x + rx + dx, y + ry + dy],
                         fill=colour + (255,))
            hi = tuple(min(255, c + 36) for c in colour)
            draw.ellipse([x - rx * 0.45 + dx, y - ry * 0.55 + dy,
                          x + rx * 0.1 + dx, y - ry * 0.05 + dy],
                         fill=hi + (255,))                          # highlight

    return draw_wrapped(img, draw_one)


MAKERS = {
    "grass_024": make_grass,
    "stone_024": make_stone,
    "wood_024": make_wood,
    "leaves_024": make_leaves,
    "dirt_path_024": make_dirt_path,
}


# --------------------------------------------------------------------------
# Seam check + main
# --------------------------------------------------------------------------

def seam_stats(img):
    """Mean |edge-to-edge| difference vs mean |adjacent column/row| difference.

    Once tiled, column SIZE-1 sits next to column 0, so a seamless texture
    has edge differences comparable to an ordinary interior step.
    """
    arr = np.asarray(img, dtype=np.float64)
    lr = np.abs(arr[:, 0] - arr[:, -1]).mean()
    tb = np.abs(arr[0, :] - arr[-1, :]).mean()
    interior_x = np.abs(np.diff(arr, axis=1)).mean()
    interior_y = np.abs(np.diff(arr, axis=0)).mean()
    return lr, tb, interior_x, interior_y


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print(f"{'texture':<18} {'size':>9} {'file':>9} {'seam L/R':>9} {'seam T/B':>9} "
          f"{'step x':>7} {'step y':>7}")
    for name, maker in MAKERS.items():
        img = maker(random.Random(SEEDS[name]))
        assert img.size == (SIZE, SIZE) and img.mode == "RGB", (name, img.size, img.mode)
        path = OUT_DIR / f"{name}.png"
        img.save(path, optimize=True)
        lr, tb, step_x, step_y = seam_stats(img)
        # Seam must look like an ordinary interior step, not a visible jump.
        assert lr < max(16.0, 3.0 * step_x), f"{name}: left/right seam {lr:.2f}"
        assert tb < max(16.0, 3.0 * step_y), f"{name}: top/bottom seam {tb:.2f}"
        print(f"{name + '.png':<18} {SIZE}x{SIZE:<4} {path.stat().st_size / 1024:7.1f}KB "
              f"{lr:9.2f} {tb:9.2f} {step_x:7.2f} {step_y:7.2f}")
    print(f"\nUncompressed VRAM per texture: {SIZE}x{SIZE}x4 = "
          f"{SIZE * SIZE * 4 / 1024 / 1024:.2f} MiB "
          f"({len(MAKERS)} textures = {len(MAKERS) * SIZE * SIZE * 4 / 1024 / 1024:.2f} MiB)")


if __name__ == "__main__":
    main()
