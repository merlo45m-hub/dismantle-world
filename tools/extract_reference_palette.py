"""
extract_reference_palette.py
Samples fixed crops of the Santa Monica reference images and writes the dominant
colour of each crop to assets/reference/santa_monica/palette.json.
The Blender generators read that file, so model colours come from the photos.

Usage:
    python3 tools/extract_reference_palette.py
"""

import json
import os

from PIL import Image

REF_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                       "assets", "reference", "santa_monica")

# name -> (image file, (left, top, right, bottom)) in 704x1525 reference pixels
CROPS = {
    "house_purple": ("ref_b.jpg", (345, 960, 372, 1030)),
    "house_pink": ("ref_b.jpg", (372, 1085, 465, 1105)),
    "house_yellow": ("ref_b.jpg", (530, 960, 585, 1005)),
    "house_charcoal": ("ref_b.jpg", (125, 945, 245, 975)),
    "roof_gray": ("ref_b.jpg", (150, 815, 255, 835)),
    "window_glow": ("ref_a.jpg", (4, 590, 22, 612)),
    "asphalt": ("ref_b.jpg", (200, 1330, 420, 1370)),
    "sand": ("ref_b.jpg", (420, 755, 600, 800)),
    "sea": ("ref_b.jpg", (100, 560, 300, 600)),
    "palm_green": ("ref_b.jpg", (30, 735, 120, 775)),
    "trunk_brown": ("ref_b.jpg", (92, 900, 112, 990)),
    "umbrella_red": ("ref_a.jpg", (625, 1012, 678, 1030)),
    "umbrella_blue": ("ref_a.jpg", (488, 735, 528, 752)),
    "umbrella_pink": ("ref_a.jpg", (438, 625, 468, 636)),
    "surfboard_orange": ("ref_a.jpg", (648, 912, 666, 950)),
    "surfboard_blue": ("ref_a.jpg", (632, 900, 646, 940)),
    "towel_pink": ("ref_a.jpg", (640, 1220, 700, 1240)),
}


def dominant(img, box, saturated=False):
    """Pick a cluster holding at least 25% of the crop.

    Default is the brightest one, so outlines and shadows do not win. Accent crops
    (umbrellas, boards, towels) pick the most saturated one, so white stripes do not win.
    """
    crop = img.crop(box).convert("RGB")
    pal = crop.quantize(colors=3, method=Image.Quantize.MEDIANCUT)
    counts = pal.getcolors()
    total = sum(n for n, _ in counts)
    flat = pal.getpalette()
    best = None
    for n, idx in counts:
        if n / total < 0.25:
            continue
        rgb = flat[idx * 3: idx * 3 + 3]
        score = (max(rgb) - min(rgb)) if saturated else sum(rgb)
        if best is None or score > best[0]:
            best = (score, rgb)
    return [round(c / 255.0, 4) for c in best[1]]


ACCENT_CROPS = {"umbrella_red", "umbrella_blue", "umbrella_pink", "surfboard_orange",
                "surfboard_blue", "towel_pink"}


def main() -> None:
    cache = {}
    out = {}
    for name, (fname, box) in CROPS.items():
        if fname not in cache:
            cache[fname] = Image.open(os.path.join(REF_DIR, fname))
        out[name] = dominant(cache[fname], box, name in ACCENT_CROPS)
        print(name, out[name])
    with open(os.path.join(REF_DIR, "palette.json"), "w", encoding="utf-8") as fh:
        json.dump(out, fh, indent=2)
    print("wrote palette.json")


if __name__ == "__main__":
    main()
