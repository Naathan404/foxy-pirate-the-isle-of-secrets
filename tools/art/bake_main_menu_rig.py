"""Bake the supplied title's Spine 3.8 layout into an exportable Godot resource.

Run from the repository root: python tools/art/bake_main_menu_rig.py
Only this title's region/weighted mesh and bone transform features are supported.
The source JSON and PNGs are never modified.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/spine/main_menu/TitleGame_parallax.json"
TARGET = ROOT / "ui/main_menu/main_menu_rig.tres"
SUPPORTED_TIMELINES = {"translate", "rotate", "scale", "shear"}


def main():
    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    for constraint in ("ik", "transform", "path"):
        if data.get(constraint):
            raise ValueError(f"Unsupported rig constraint: {constraint}")
    for name, clip in data["animations"].items():
        if set(clip) != {"bones"}:
            raise ValueError(f"Unsupported animation tracks in {name}")
        for bone, timelines in clip["bones"].items():
            if not set(timelines) <= SUPPORTED_TIMELINES:
                raise ValueError(f"Unsupported timeline: {name}/{bone}")
    attachments = data["skins"][0]["attachments"]
    for slot, entries in attachments.items():
        for attachment in entries.values():
            if attachment.get("type", "region") not in ("region", "mesh"):
                raise ValueError(f"Unsupported attachment: {slot}")
        if not (SOURCE.parent / (slot + ".png")).is_file():
            raise FileNotFoundError(f"Missing PNG for slot {slot}")
    lines = ['[gd_resource type="Resource" format=3]', ""]
    for name in attachments:
        lines.append(
            '[ext_resource type="Texture2D" path="res://assets/spine/main_menu/'
            + name + '.png" id="' + name + '"]'
        )
    lines += ["", "[resource]"]
    rig = {key: data[key] for key in ("skeleton", "bones", "slots", "skins", "animations")}
    lines.append("metadata/rig = " + json.dumps(rig, separators=(",", ":")))
    textures = ", ".join(
        json.dumps(name) + ': ExtResource("' + name + '")' for name in attachments
    )
    lines.append("metadata/textures = {" + textures + "}")
    TARGET.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"Baked {len(data['bones'])} bones, {len(attachments)} layers into {TARGET.name}")


if __name__ == "__main__":
    main()
