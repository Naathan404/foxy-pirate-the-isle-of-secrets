"""Pack Venom Vine ImageGen atlases with one scale and a measured root pivot.

Usage: python tools/art/build_coral_vine_assets.py regular.png elite.png effects.png
Source images stay outside runtime assets. No palette reduction or lossy PNG encoding.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets/sprites/enemies/venom_vine"
OUTPUT = ROOT / "output/imagegen/coral_venom_vine"
CELL = 256
BASELINE = 248
THEME = "coral"


def split_grid(path, columns, rows):
    source = Image.open(path).convert("RGBA")
    # Discard almost invisible generation residue before measuring cell bounds.
    # Keep the remaining antialiased edge values and the original straight RGB.
    source.putalpha(source.getchannel("A").point(lambda alpha: 0 if alpha < 8 else alpha))
    frames = []
    for row in range(rows):
        for col in range(columns):
            bounds = (round(col * source.width / columns),
                      round(row * source.height / rows),
                      round((col + 1) * source.width / columns),
                      round((row + 1) * source.height / rows))
            frames.append(source.crop(bounds))
    return frames


def split_body_grid(path):
    source = Image.open(path).convert("RGBA")
    source.putalpha(source.getchannel("A").point(lambda alpha: 0 if alpha < 8 else alpha))
    columns, rows = 6, 5
    primary = {}
    for part in connected_components(source.getchannel("A")):
        box = (min(x for x, _ in part), min(y for _, y in part),
               max(x for x, _ in part) + 1, max(y for _, y in part) + 1)
        col = min(columns - 1, int((box[0] + box[2]) * 0.5 * columns / source.width))
        row = min(rows - 1, int((box[1] + box[3]) * 0.5 * rows / source.height))
        if (row, col) not in primary:
            primary[row, col] = box
    if len(primary) != columns * rows:
        raise ValueError("Could not identify all 30 body poses in the source atlas")
    # ImageGen rows can drift by a few pixels. Cut the transparent gap between actual
    # silhouettes instead of cutting off a branch at a mathematically equal row boundary.
    row_edges = [0]
    for row in range(rows - 1):
        upper_bottom = max(primary[row, col][3] for col in range(columns))
        lower_top = min(primary[row + 1, col][1] for col in range(columns))
        if lower_top - upper_bottom < 4:
            raise ValueError(f"Source rows {row}/{row + 1} overlap or have no clean gutter")
        row_edges.append(round((upper_bottom + lower_top) * 0.5))
    row_edges.append(source.height)
    result = []
    for row in range(rows):
        for col in range(columns):
            result.append(source.crop((round(col * source.width / columns), row_edges[row],
                                       round((col + 1) * source.width / columns), row_edges[row + 1])))
    (OUTPUT / (path.stem + "_source_rows.json")).write_text(
        json.dumps({"row_edges": row_edges, "width": source.width, "height": source.height},
                   indent=2) + "\n", encoding="utf-8")
    return result


def normalize(frames, cell=CELL, baseline=BASELINE, max_width=224, max_height=216):
    bounds = [frame.getchannel("A").getbbox() for frame in frames]
    width = max(box[2] - box[0] for box in bounds if box)
    height = max(box[3] - box[1] for box in bounds if box)
    ratio = min(max_width / width, max_height / height, 1.0)
    result = []
    for frame, box in zip(frames, bounds):
        canvas = Image.new("RGBA", (cell, cell))
        if box:
            cropped = frame.crop(box)
            size = (max(1, round(cropped.width * ratio)),
                    max(1, round(cropped.height * ratio)))
            cropped = cropped.resize(size, Image.Resampling.LANCZOS)
            canvas.alpha_composite(cropped, ((cell - size[0]) // 2, baseline - size[1]))
        result.append(canvas)
    return result


def connected_components(alpha, threshold=32):
    """Find solid parts; detached spit/motion marks must not move the root pivot."""
    pixels = alpha.load()
    visited = set()
    parts = []
    for y in range(alpha.height):
        for x in range(alpha.width):
            if (x, y) in visited or pixels[x, y] < threshold:
                continue
            pending = [(x, y)]
            part = []
            visited.add((x, y))
            while pending:
                px, py = pending.pop()
                part.append((px, py))
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1),
                               (-1, -1), (1, -1), (-1, 1), (1, 1)]:
                    nx, ny = px + dx, py + dy
                    if (0 <= nx < alpha.width and 0 <= ny < alpha.height
                            and (nx, ny) not in visited and pixels[nx, ny] >= threshold):
                        visited.add((nx, ny))
                        pending.append((nx, ny))
            parts.append(part)
    return sorted(parts, key=len, reverse=True)


def normalize_body(frames, prefix):
    anchors = []
    bounds = []
    for frame in frames:
        parts = connected_components(frame.getchannel("A"))
        if not parts:
            raise ValueError("Body cell has no painted root/mud contact")
        body = parts[0]
        bottom = max(y for _, y in body) + 1
        # Measure only the planted root collar, not the spitting mouth or its droplets.
        band_height = max(4, round(frame.height * 0.06))
        roots = [(x, y) for x, y in body if y >= bottom - band_height]
        anchor_x = (min(x for x, _ in roots) + max(x for x, _ in roots) + 1) * 0.5
        anchors.append((anchor_x, bottom))
        bounds.append(frame.getchannel("A").getbbox())
    left = max(x - box[0] for (x, _), box in zip(anchors, bounds))
    right = max(box[2] - x for (x, _), box in zip(anchors, bounds))
    height = max(y - box[1] for (_, y), box in zip(anchors, bounds))
    # All poses share this scale. Moving the head or adding a projectile cannot resize a pose.
    ratio = min(1.25, 112 / max(left, right), 216 / height)
    result = []
    audit = []
    for index, (frame, box, (anchor_x, anchor_y)) in enumerate(zip(frames, bounds, anchors)):
        crop = frame.crop(box)
        size = (max(1, round(crop.width * ratio)), max(1, round(crop.height * ratio)))
        resized = crop.resize(size, Image.Resampling.LANCZOS)
        # Account for integer resampling independently on each axis before placing the pivot.
        local_x = (anchor_x - box[0]) * size[0] / crop.width
        local_y = (anchor_y - box[1]) * size[1] / crop.height
        target_x = round(CELL / 2 - local_x)
        target_y = round(BASELINE - local_y)
        if not (0 <= target_x and target_x + size[0] <= CELL
                and 0 <= target_y and target_y + size[1] <= CELL):
            raise ValueError(f"{prefix} cell {index}: would clip outside its runtime cell")
        canvas = Image.new("RGBA", (CELL, CELL))
        canvas.alpha_composite(resized, (target_x, target_y))
        root_after = (target_x + local_x, target_y + local_y)
        if abs(root_after[0] - CELL / 2) > 0.5 or abs(root_after[1] - BASELINE) > 0.5:
            raise ValueError(f"{prefix} cell {index}: root pivot drift")
        audit.append({"source_index": index, "source_cell": list(frame.size),
                      "source_root": [anchor_x, anchor_y], "uniform_scale": ratio,
                      "runtime_root": list(root_after), "alpha_bounds": list(canvas.getbbox())})
        result.append(canvas)
    (OUTPUT / (prefix + "frame_alignment.json")).write_text(
        json.dumps(audit, indent=2) + "\n", encoding="utf-8")
    return result


def pack(frames, columns):
    cell = frames[0].width
    canvas = Image.new("RGBA", (cell * columns, cell * ((len(frames) + columns - 1) // columns)))
    for index, frame in enumerate(frames):
        canvas.alpha_composite(frame, ((index % columns) * cell, (index // columns) * cell))
    return canvas


def save_sheet(name, frames, columns, manifest):
    path = ASSETS / name
    before = path.stat().st_size if path.exists() else None
    prior_manifest = OUTPUT / "asset_manifest.json"
    if not prior_manifest.exists():
        baseline_manifest = OUTPUT / "before_revision/manifest.json"
        if baseline_manifest.exists():
            for prior in json.loads(baseline_manifest.read_text(encoding="utf-8")):
                if Path(prior["path"]).name == name:
                    before = prior["bytes"]
    if prior_manifest.exists():
        for prior in json.loads(prior_manifest.read_text(encoding="utf-8")):
            if Path(prior["path"]).name == name:
                before = prior["bytes_before"]
    sheet = pack(frames, columns)
    sheet.save(path, optimize=True, compress_level=9)
    manifest.append({"path": str(path.relative_to(ROOT)).replace("\\", "/"),
                     "width": sheet.width, "height": sheet.height,
                     "bytes_before": before, "bytes": path.stat().st_size,
                     "rgba8_bytes": sheet.width * sheet.height * 4,
                     "columns": columns, "frames": len(frames)})


def body_sheets(path, prefix, manifest):
    frames = split_body_grid(path)
    frames = normalize_body(frames, prefix)
    save_sheet(prefix + "active_sheet.png", frames[:18], 6, manifest)
    save_sheet(prefix + "dormant.png", frames[18:24], 6, manifest)
    save_sheet(prefix + "burrow.png", frames[24:30], 3, manifest)
    return frames


def preview(regular, elite):
    # Native-size samples on light ground and dark foliage backgrounds.
    board = Image.new("RGB", (CELL * 8, CELL * 4))
    draw = ImageDraw.Draw(board)
    samples = [0, 1, 2, 6, 12, 5, 18, 27]
    light, dark = ("#a29b79", "#22372b") if THEME == "misty" else ("#e9c3ac", "#163b48")
    for row, (frames, color) in enumerate([
            (regular, light), (regular, dark), (elite, light), (elite, dark)]):
        for col, index in enumerate(samples):
            draw.rectangle((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL), fill=color)
            board.paste(frames[index], (col * CELL, row * CELL), frames[index])
    board.save(OUTPUT / "native_size_review.png", optimize=True)
    # Preview uses the actual atlas frames; Godot adds continuous squash/sway tracks.
    sequence = [19, 18, 19, 20, 19, 21, 22, 0, 1, 1, 2, 3, 0, 4, 0,
                24, 25, 26, 27, 28, 29, 28, 27, 26, 25, 24, 0, 4, 5]
    images = []
    for index in sequence:
        frame = Image.new("RGB", (CELL * 2, CELL), light)
        frame.paste(regular[index], (0, 0), regular[index])
        frame.paste(elite[index], (CELL, 0), elite[index])
        images.append(frame)
    images[0].save(OUTPUT / "animation_preview.webp", save_all=True,
                   append_images=images[1:], duration=180, loop=0, lossless=True)


def animation_track(index, property_name, times, values, discrete=True):
    def array(items):
        return ", ".join(str(item) for item in items)
    return (
        f'tracks/{index}/type = "value"\n'
        f'tracks/{index}/path = NodePath("Sprite3D:{property_name}")\n'
        f'tracks/{index}/interp = 1\n'
        f'tracks/{index}/keys = {{\n'
        f'"times": PackedFloat32Array({array(times)}),\n'
        f'"transitions": PackedFloat32Array({array([1] * len(times))}),\n'
        f'"update": {1 if discrete else 0},\n'
        f'"values": [{array(values)}]\n}}\n'
    )


def build_animation_library():
    clips = []
    entries = []

    def clip(name, duration, times, frames, flip=False, loop=False, scales=None):
        block = f'[sub_resource type="Animation" id="{name}"]\n'
        block += f'resource_name = "{name}"\nlength = {duration}\n'
        if loop:
            block += 'loop_mode = 1\n'
        block += animation_track(0, "frame", times, frames)
        block += animation_track(1, "flip_h", [0], [str(flip).lower()])
        if scales is None:
            scales = [(0, 1, 1)]
        block += animation_track(2, "scale", [sample[0] for sample in scales],
                                 [f"Vector3({x}, {y}, 1)" for _, x, y in scales], False)
        clips.append(block)
        entries.append(f'&"{name}": SubResource("{name}")')

    clip("RESET", 0.001, [0], [0])
    clip("dormant_sway", 1.6, [0, 0.4, 0.8, 1.2], [1, 0, 1, 2], loop=True,
         scales=[(0, 1, 1), (0.4, 1.015, 0.99), (0.8, 1, 1), (1.2, 0.99, 1.01), (1.6, 1, 1)])
    clip("wake", 0.45, [0, 0.12, 0.26, 0.38], [1, 3, 4, 4],
         scales=[(0, 1, 1), (0.26, 0.96, 1.04), (0.45, 1, 1)])
    clip("retract", 0.35, [0, 0.1, 0.22, 0.3], [4, 5, 3, 1])
    for direction, row, flip in [("down", 0, False), ("right", 1, False),
                                  ("left", 1, True), ("up", 2, False)]:
        base = row * 6
        clip("idle_" + direction, 1.2, [0], [base], flip, True,
             [(0, 1, 1), (0.6, 1.015, 0.985), (1.2, 1, 1)])
        clip("charge_" + direction, 0.3, [0], [base + 1], flip, True,
             [(0, 1.025, 0.98), (0.15, 0.985, 1.025), (0.3, 1.025, 0.98)])
        clip("shoot_" + direction, 0.3, [0, 0.09, 0.24], [base + 2, base + 3, base], flip,
             scales=[(0, 0.95, 1.06), (0.09, 1.06, 0.95), (0.3, 1, 1)])
        clip("recover_" + direction, 0.45, [0, 0.08, 0.3], [base + 2, base + 3, base], flip,
             scales=[(0, 1.04, 0.97), (0.45, 1, 1)])
        clip("hit_" + direction, 0.22, [0, 0.16], [base + 4, base], flip,
             scales=[(0, 1.04, 0.96), (0.22, 1, 1)])
        clip("death_" + direction, 0.32, [0, 0.12], [base + 4, base + 5], flip,
             scales=[(0, 1, 1), (0.32, 1.04, 0.94)])
        clip("thorn_charge_" + direction, 0.36, [0], [base + 1], flip, True,
             [(0, 1.04, 0.94), (0.18, 1.1, 0.87), (0.36, 1.04, 0.94)])
        clip("thorn_strike_" + direction, 0.4, [0, 0.12, 0.3],
             [base + 3, base + 2, base], flip,
             scales=[(0, 1.14, 0.82), (0.12, 0.95, 1.08), (0.4, 1, 1)])
    header = '[gd_resource type="AnimationLibrary" format=3 uid="uid://dy2p4e7p58nu7"]\n\n'
    resource = header + "\n".join(clips) + '\n[resource]\n_data = {\n'
    resource += ",\n".join(entries) + "\n}\n"
    path = ROOT / "gameplay/enemies/venom_vine/venom_vine_anims.tres"
    path.write_text(resource, encoding="utf-8", newline="\n")


def main():
    global OUTPUT, THEME
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("regular", type=Path)
    parser.add_argument("elite", type=Path)
    parser.add_argument("effects", type=Path)
    parser.add_argument("--output-dir", type=Path, default=OUTPUT)
    parser.add_argument("--theme", choices=["coral", "misty"], default="coral")
    args = parser.parse_args()
    OUTPUT = args.output_dir.resolve()
    THEME = args.theme
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (OUTPUT / ".gdignore").touch()
    manifest = []
    regular = body_sheets(args.regular, "venom_vine_", manifest)
    elite = body_sheets(args.elite, "elite_venom_vine_", manifest)
    effects = split_grid(args.effects, 4, 6)
    # Preserve each effect's relative size within its family and all alpha edges.
    glob = normalize(effects[:8], baseline=240, max_width=216, max_height=216)
    # Projectiles/puddles use centered pivots, while upright roots use a ground pivot.
    for index, frame in enumerate(glob):
        box = frame.getbbox()
        if box:
            crop = frame.crop(box)
            centered = Image.new("RGBA", (CELL, CELL))
            centered.alpha_composite(crop, ((CELL - crop.width) // 2, (CELL - crop.height) // 2))
            glob[index] = centered
    save_sheet("venom_glob_and_pool.png", glob, 4, manifest)
    roots = normalize(effects[8:16], baseline=240, max_width=216, max_height=216)
    save_sheet("venom_vine_elite_roots.png", roots, 4, manifest)
    tunnel = normalize(effects[16:20], baseline=240, max_width=224, max_height=224)
    for index, frame in enumerate(tunnel):
        if index == 1:
            # The tunnel dot is upright; its consumers use the root pivot.
            continue
        box = frame.getbbox()
        crop = frame.crop(box)
        tunnel[index] = Image.new("RGBA", (CELL, CELL))
        tunnel[index].alpha_composite(crop, ((CELL - crop.width) // 2, (CELL - crop.height) // 2))
    save_sheet("venom_vine_tunnel_trail.png", tunnel, 4, manifest)
    particles = normalize(effects[20:24], cell=128, baseline=120, max_width=104, max_height=104)
    for index, frame in enumerate(particles):
        box = frame.getbbox()
        crop = frame.crop(box)
        particles[index] = Image.new("RGBA", (128, 128))
        particles[index].alpha_composite(crop, ((128 - crop.width) // 2, (128 - crop.height) // 2))
    save_sheet("venom_acid_particles.png", particles, 4, manifest)
    build_animation_library()
    preview(regular, elite)
    (OUTPUT / "asset_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
