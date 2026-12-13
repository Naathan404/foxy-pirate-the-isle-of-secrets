"""Repacks a Spine atlas export into one smaller page, so the skeleton draws from one texture.

Usage:
    python tools/spine/pack_atlas.py <input.atlas> <output.atlas> [--scale 0.5]
        [--prefix-scale fx/=0.35 ...] [--width 4096] [--strip-json <skeleton.spine-json>
        --drop <animation> ...]

Every region is unrotated, resized by its scale and packed again; the atlas keeps each region's
original size and offsets in proportion, so the skeleton needs no change. Pages are expected to be
premultiplied (as Spine exports them) and stay so; the output declares `pma: true`.
`--strip-json` rewrites the converted skeleton in place without the clips named by `--drop`.
Needs Pillow.
"""

import argparse
import json
import os

from PIL import Image, ImageChops

PADDING = 2
MIN_SIDE = 4


def read_atlas(path):
    """Returns [(name, image, offset, original size)] with offsets from the bottom left."""
    regions = []
    folder = os.path.dirname(path)
    page = None
    current = None
    for line in open(path, encoding="utf-8").read().splitlines():
        if not line.strip():
            page = None
            current = None
        elif page is None:
            page = Image.open(os.path.join(folder, line.strip())).convert("RGBA")
        elif line.startswith(" "):
            key, value = (part.strip() for part in line.split(":", 1))
            current[key] = value
        elif ":" not in line:
            current = {"name": line.strip(), "page": page}
            regions.append(current)
    return [load_region(region) for region in regions]


def load_region(region):
    x, y = pair(region["xy"])
    width, height = pair(region["size"])
    rotated = region["rotate"] == "true"
    box = (x, y, x + (height if rotated else width), y + (width if rotated else height))
    image = region["page"].crop(box)
    if rotated:
        image = image.transpose(Image.Transpose.ROTATE_270)
    return region["name"], image, pair(region["offset"]), pair(region["orig"])


def pair(text):
    first, second = text.split(",")
    return int(first), int(second)


def shrink(image, scale):
    size = tuple(max(MIN_SIDE, round(side * scale)) for side in image.size)
    # Premultiplied pixels can be filtered directly: no colour bleeds from clear areas.
    small = image.resize(size, Image.Resampling.LANCZOS)
    # Lanczos can overshoot a colour above its alpha, which would glow when unmultiplied.
    *channels, alpha = small.split()
    return Image.merge("RGBA", [ImageChops.darker(c, alpha) for c in channels] + [alpha])


def pack(sizes, page_width):
    """Skyline packing, tallest first. Returns the positions and the page height."""
    skyline = [(0, 0, page_width)]
    positions = [None] * len(sizes)
    for index in sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0])):
        width, height = sizes[index][0] + PADDING, sizes[index][1] + PADDING
        best = None
        for start, (x, _, _) in enumerate(skyline):
            if x + width > page_width:
                break
            top = 0
            uncovered = width
            for _, segment_y, segment_width in skyline[start:]:
                top = max(top, segment_y)
                uncovered -= segment_width
                if uncovered <= 0:
                    break
            if best is None or top < best[1]:
                best = (x, top)
        x, y = best
        positions[index] = (x + PADDING // 2, y + PADDING // 2)
        updated = [(x, y + height, width)]
        for segment_x, segment_y, segment_width in skyline:
            end = segment_x + segment_width
            if segment_x < x:
                updated.append((segment_x, segment_y, min(end, x) - segment_x))
            if end > x + width:
                begin = max(segment_x, x + width)
                updated.append((begin, segment_y, end - begin))
        skyline = sorted(updated)
    return positions, max(y for _, y, _ in skyline)


def strip_animations(path, dropped):
    data = json.load(open(path, encoding="utf-8"))
    for name in dropped:
        del data["animations"][name]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        json.dump(data, file, separators=(",", ":"), ensure_ascii=False)


def scaled(values, ratio):
    return round(values[0] * ratio[0]), round(values[1] * ratio[1])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source")
    parser.add_argument("target")
    parser.add_argument("--scale", type=float, default=0.5)
    parser.add_argument("--prefix-scale", nargs="*", default=[])
    parser.add_argument("--width", type=int, default=4096)
    parser.add_argument("--strip-json")
    parser.add_argument("--drop", nargs="*", default=[])
    args = parser.parse_args()
    prefixes = [(p, float(s)) for p, s in (entry.split("=") for entry in args.prefix_scale)]

    packed = []
    for name, image, offset, original in read_atlas(args.source):
        scale = next((s for prefix, s in prefixes if name.startswith(prefix)), args.scale)
        small = shrink(image, scale)
        # The real ratio per axis (sizes are rounded) keeps the artwork exactly in place.
        ratio = (small.width / image.width, small.height / image.height)
        packed.append((name, small, scaled(offset, ratio), scaled(original, ratio)))
    positions, height = pack([entry[1].size for entry in packed], args.width)
    height = (height + 3) // 4 * 4
    page = Image.new("RGBA", (args.width, height))
    page_name = os.path.splitext(os.path.basename(args.target))[0] + ".png"
    lines = ["", page_name, f"size: {args.width},{height}", "format: RGBA8888"]
    lines += ["filter: Linear,Linear", "repeat: none", "pma: true"]
    for (name, image, offset, original), (x, y) in zip(packed, positions):
        page.paste(image, (x, y))
        lines += [name, "  rotate: false", f"  xy: {x}, {y}"]
        lines += [f"  size: {image.width}, {image.height}"]
        lines += [f"  orig: {original[0]}, {original[1]}", f"  offset: {offset[0]}, {offset[1]}"]
        lines += ["  index: -1"]
    page.save(os.path.join(os.path.dirname(args.target), page_name), optimize=True)
    with open(args.target, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines) + "\n")
    if args.strip_json:
        strip_animations(args.strip_json, args.drop)
    print(f"{len(packed)} regions -> {page_name} {args.width}x{height}")


if __name__ == "__main__":
    main()
