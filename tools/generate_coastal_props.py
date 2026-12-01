"""
generate_coastal_props.py
Palm tree, lifeguard tower, striped beach umbrellas and upright surfboards for the
Santa Monica region. Colours are read from the reference palette (palette.json).
Writes .glb files to assets/models/custom/.

Usage:
    blender -b -P tools/generate_coastal_props.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from coastal_common import Builder, WHITE, load_palette, make_mat  # noqa: E402


def lighten(c, k):
    return tuple(min(1.0, v * k) for v in c)


def build_palm_tree(pal):
    b = Builder("PalmTree")
    bark = make_mat("PalmBark", pal["trunk_brown"], 0.85)
    frond = make_mat("PalmFrond", pal["palm_green"], 0.6)
    frond_lt = make_mat("PalmFrondLight", lighten(pal["palm_green"], 1.45), 0.6)
    nut = make_mat("Coconut", pal["trunk_brown"], 0.5)

    # Segmented trunk: alternating radius gives the ringed bark seen in the references.
    path = [(0.0, 0.0), (0.04, 0.9), (0.12, 1.8), (0.25, 2.7), (0.44, 3.6),
            (0.70, 4.5), (1.02, 5.4), (1.25, 5.8)]
    rings = []
    for i, (x, z) in enumerate(path):
        base_r = 0.24 - 0.016 * i
        rings.append((x, 0.0, z, base_r * (1.12 if i % 2 else 1.0)))
    b.tube(rings, 8, bark)

    crown = (1.25, 0.0, 5.8)
    for f in range(8):
        theta = f * 2.0 * math.pi / 8
        dx, dy = math.cos(theta), math.sin(theta)
        pairs = []
        for s in range(5):
            t = s / 4.0
            dist = t * 2.4
            zoff = 0.25 * math.sin(t * math.pi * 0.7) - 1.1 * t * t
            width = 0.08 if s == 0 else (0.02 if s == 4 else 0.38 * math.sin(t * math.pi))
            cx, cy, cz = crown[0] + dx * dist, crown[1] + dy * dist, crown[2] + zoff
            px, py = -dy * width * 0.5, dx * width * 0.5
            pairs.append(((cx + px, cy + py, cz), (cx - px, cy - py, cz)))
        b.quad_strip(pairs, frond if f % 2 == 0 else frond_lt)
    for k in range(3):
        a = k * 2.0 * math.pi / 3
        b.box((crown[0] + 0.18 * math.cos(a), 0.18 * math.sin(a), crown[2] - 0.2),
              (0.16, 0.16, 0.16), nut)
    b.finish("palm_tree.glb")


def build_lifeguard_tower(pal):
    b = Builder("LifeguardTower")
    timber = make_mat("TowerTimber", pal["trunk_brown"], 0.85)
    wall = make_mat("TowerWall", pal["umbrella_blue"], 0.6)
    stripe = make_mat("TowerStripe", pal["umbrella_red"], 0.6)
    roof = make_mat("TowerRoof", pal["roof_gray"], 0.7)
    trim = make_mat("TowerTrim", WHITE, 0.4)
    glass = make_mat("TowerGlass", pal["window_glow"], 0.3, emit=0.8)

    stilt_h = 2.8
    for cx in (-1, 1):
        for cz in (-1, 1):
            b.box((cx * 1.15, cz * 0.95, stilt_h / 2), (0.14, 0.14, stilt_h), timber)
    b.box((0, 0, stilt_h + 0.06), (2.6, 2.2, 0.12), timber)
    for sx in (-1, 1):
        b.box((sx * 1.28, 0, stilt_h + 0.45), (0.05, 2.2, 0.7), trim)  # deck rails
    b.box((0, -0.15, stilt_h + 0.12 + 0.8), (1.7, 1.5, 1.6), wall)
    b.box((0, -0.15, stilt_h + 0.12 + 1.15), (1.74, 1.54, 0.25), stripe)
    b.box((0, 0.62, stilt_h + 0.12 + 0.95), (1.2, 0.05, 0.5), glass)
    b.gable_roof((0, -0.15, stilt_h + 1.84), (2.1, 2.0), 0.55, roof)
    # Ladder / access ramp on the rear side
    b.box((0, -1.8, stilt_h / 2), (0.5, 0.12, stilt_h + 0.1), trim, 0.0)
    b.finish("lifeguard_tower.glb")


def build_umbrella(pal, name, filename, color_key):
    b = Builder(name)
    stripe_a = make_mat(name + "A", pal[color_key], 0.8)
    stripe_b = make_mat(name + "B", WHITE, 0.8)
    pole = make_mat(name + "Pole", pal["roof_gray"], 0.5, 0.5)
    sand = make_mat(name + "Sand", pal["sand"], 0.95)

    b.box((0, 0, 0.1), (0.5, 0.5, 0.2), sand)
    b.box((0, 0, 1.2), (0.06, 0.06, 2.4), pole)
    rim_r, rim_z, apex_z, sides = 1.4, 2.0, 2.55, 8
    rim = [(rim_r * math.cos(i * 2 * math.pi / sides),
            rim_r * math.sin(i * 2 * math.pi / sides), rim_z) for i in range(sides + 1)]
    for i in range(sides):
        b.tri((0, 0, apex_z), rim[i], rim[i + 1], stripe_a if i % 2 == 0 else stripe_b)
    b.finish(filename)


def build_surfboard(pal, name, filename, color_key):
    b = Builder(name)
    deck = make_mat(name + "Deck", pal[color_key], 0.35)
    stripe = make_mat(name + "Stripe", WHITE, 0.35)
    sand = make_mat(name + "Sand", pal["sand"], 0.95)

    right = [(0.0, 2.0), (0.14, 1.75), (0.24, 1.2), (0.25, 0.7), (0.2, 0.2), (0.08, 0.02)]
    left = [(-x, z) for x, z in reversed(right)]
    outline = right + left
    b.extrude_outline_xz(outline, 0.07, (0.0, 0.0, 0.4), deck)
    b.box((0.0, -0.045, 1.3), (0.05, 0.02, 1.7), stripe)
    b.box((0.0, 0.1, 0.55), (0.03, 0.18, 0.3), stripe)  # fin
    b.box((0.0, 0.0, 0.2), (0.7, 0.5, 0.4), sand)
    b.finish(filename)


if __name__ == "__main__":
    palette = load_palette()
    print("=== COASTAL PROPS FROM REFERENCE PALETTE ===")
    build_palm_tree(palette)
    build_lifeguard_tower(palette)
    build_umbrella(palette, "UmbrellaRed", "umbrella_striped_red.glb", "umbrella_red")
    build_umbrella(palette, "UmbrellaBlue", "umbrella_striped_blue.glb", "umbrella_blue")
    build_surfboard(palette, "SurfboardOrange", "surfboard_upright_orange.glb", "surfboard_orange")
    build_surfboard(palette, "SurfboardBlue", "surfboard_upright_blue.glb", "surfboard_blue")
    print("=== PROPS EXPORTED ===")
