"""
generate_coastal_buildings.py
Stacked-box Santa Monica beach houses (gray pitched roofs; purple, pink, yellow and
charcoal siding) and the pier Ferris wheel. Colours come from the reference palette.
Front of each house faces Blender +Y (glTF -Z). Writes .glb to assets/models/custom/.

Usage:
    blender -b -P tools/generate_coastal_buildings.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from coastal_common import Builder, WHITE, load_palette, make_mat  # noqa: E402


def build_house(pal, name, filename, wall_key, upper_key, floors, door_key):
    b = Builder(name)
    wall = make_mat(name + "Wall", pal[wall_key], 0.75)
    upper = make_mat(name + "Upper", pal[upper_key], 0.75)
    roof = make_mat("HouseRoof", pal["roof_gray"], 0.8)
    glass = make_mat("HouseWindow", pal["window_glow"], 0.3, emit=1.2)
    door = make_mat(name + "Door", pal[door_key], 0.6)
    trim = make_mat("HouseTrim", WHITE, 0.5)

    w, d, fh = 3.2, 3.6, 2.0
    for i in range(floors):
        shrink = 1.0 - 0.08 * i
        # Offset each upper box toward the back so the front reads as stacked blocks.
        b.box((0, -0.12 * i, fh * i + fh / 2), (w * shrink, d * shrink, fh),
              wall if i % 2 == 0 else upper)
        if i > 0:  # balcony slab and rail on the front of each stacked box
            by = (d * shrink) / 2.0 - 0.12 * i + 0.25
            b.box((0, by, fh * i + 0.06), (w * shrink * 0.8, 0.5, 0.12), trim)
            b.box((0, by + 0.23, fh * i + 0.45), (w * shrink * 0.8, 0.04, 0.6), trim)
    top = fh * floors
    shrink = 1.0 - 0.08 * (floors - 1)
    b.box((0, -0.12 * (floors - 1), top + 0.1), (w * shrink * 1.08, d * shrink * 1.08, 0.2), trim)
    b.gable_roof((0, -0.12 * (floors - 1), top + 0.2),
                 (w * shrink * 1.08, d * shrink * 1.08), 1.1, roof)

    front = d / 2.0 + 0.03
    b.box((0, front, 0.8), (2.0, 0.06, 1.6), door)  # garage door
    for k in range(3):
        b.box((0, front + 0.035, 0.3 + k * 0.5), (2.0, 0.02, 0.05), trim)
    for i in range(1, floors):
        fy = (d * (1.0 - 0.08 * i)) / 2.0 - 0.12 * i + 0.03
        z = fh * i + 1.1
        b.box((-0.8, fy, z), (0.7, 0.06, 0.9), glass)
        b.box((0.8, fy, z), (0.7, 0.06, 0.9), glass)
    b.box((1.25, front, 1.6), (0.5, 0.06, 0.6), glass)
    b.finish(filename)


def build_ferris_wheel(pal):
    b = Builder("FerrisWheel")
    frame = make_mat("WheelFrame", WHITE, 0.5, 0.3)
    rim = make_mat("WheelRim", pal["sea"], 0.4, 0.2, emit=0.6)
    cabins = [make_mat("Cabin%d" % i, pal[k], 0.5, emit=0.5) for i, k in
              enumerate(["house_pink", "house_yellow", "house_purple", "umbrella_red"])]

    radius, hub_z, spokes = 4.0, 5.0, 8
    for sx in (-1, 1):
        b.box((sx * 1.2, 0, hub_z / 2), (0.25, 0.25, hub_z + 0.4), frame)
    b.box((0, 0, hub_z), (0.6, 0.6, 0.6), frame)
    seg_len = 2.0 * radius * math.sin(math.pi / spokes)
    for i in range(spokes):
        ang = i * 2.0 * math.pi / spokes
        mid = ang + math.pi / spokes
        b.box((radius * math.cos(mid), 0, hub_z + radius * math.sin(mid)),
              (seg_len * 0.98, 0.12, 0.12), rim, -(mid + math.pi / 2.0))
        b.box((radius * 0.5 * math.cos(ang), 0, hub_z + radius * 0.5 * math.sin(ang)),
              (radius, 0.08, 0.08), frame, -ang)
        b.box((radius * math.cos(ang), 0, hub_z + radius * math.sin(ang) - 0.45),
              (0.7, 0.5, 0.6), cabins[i % 4])
    b.finish("ferris_wheel.glb")


if __name__ == "__main__":
    palette = load_palette()
    print("=== COASTAL BUILDINGS FROM REFERENCE PALETTE ===")
    build_house(palette, "BeachHousePink", "beach_house_pink.glb", "house_pink", "house_purple", 3, "house_pink")
    build_house(palette, "BeachHouseYellow", "beach_house_yellow.glb", "house_yellow", "roof_gray", 2, "roof_gray")
    build_house(palette, "BeachHouseDark", "beach_house_dark.glb", "house_charcoal", "roof_gray", 3, "house_charcoal")
    build_house(palette, "BeachHousePurple", "beach_house_purple.glb", "house_purple", "house_pink", 3, "house_pink")
    build_ferris_wheel(palette)
    print("=== BUILDINGS EXPORTED ===")
