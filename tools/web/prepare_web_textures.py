"""Shrinks texture imports for the Web export so every file fits the itch.io limit.

Run only in a throwaway checkout (CI) after the Windows export: it rewrites `.import` files,
and Godot must import again before the Web export. The Windows build keeps the original
settings.

- Lossless textures (compress/mode=0) become lossy WebP.
- VRAM-compressed textures (compress/mode=2, S3TC on the Web) become Basis Universal, which
  stays compressed on the GPU and takes far less space in the pack.
- Basis Universal textures (compress/mode=4) get rate-distortion optimisation (RDO), which
  makes them compress better.
- Data textures stay lossless: lossy noise would move the shoreline in the water shader.
- Large icons are downscaled, which cuts GPU memory. Only art whose on-screen size does not
  depend on its pixel size belongs in this list.

Usage: python tools/web/prepare_web_textures.py [project_dir]
"""
import pathlib
import re
import sys

LOSSY_QUALITY = "0.85"
BASIS_RDO_QUALITY_LOSS = "2.0"
# Distance fields read by shaders as data.
KEEP_LOSSLESS_SUFFIXES = ("_shore.png",)
RASTER_SUFFIXES = (".png", ".jpg", ".jpeg", ".webp")
# Source art is about 1254 px; menus and pickups show it far smaller than this.
ICON_SIZE_LIMIT_PIXELS = "512"
# Do not add textures cut by pixel regions (HUD slots), used by TextureProgressBar, or
# placed on a Sprite3D with a fixed pixel_size (coin, tide pearl, quest notices).
SIZE_LIMITED_PATHS = (
    "assets/sprites/charms/",
    "assets/sprites/items/blueprints/",
    "assets/sprites/items/equipment/",
    "assets/sprites/items/materials/",
    "assets/sprites/items/potions/",
    "assets/sprites/items/Boss_Diary.png",
    "assets/sprites/items/Key_",
    "assets/sprites/items/shotgun_shells.png",
    "assets/ui/player_hud/weapon_skills/",
)


def _set_param(text: str, key: str, value: str) -> str:
    pattern = re.compile(r"^" + re.escape(key) + r"=.*$", re.MULTILINE)
    if pattern.search(text):
        return pattern.sub(key + "=" + value, text)
    return text.rstrip("\n") + "\n" + key + "=" + value + "\n"


def main() -> None:
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    lossy = basis = limited = 0
    for path in root.rglob("*.import"):
        if ".godot" in path.parts or ".git" in path.parts:
            continue
        source = path.name[: -len(".import")].lower()
        text = path.read_text(encoding="utf-8")
        if 'importer="texture"' not in text:
            continue
        original = text
        relative = path.relative_to(root).as_posix()[: -len(".import")]
        if relative.startswith(SIZE_LIMITED_PATHS):
            text = _set_param(text, "process/size_limit", ICON_SIZE_LIMIT_PIXELS)
            limited += 1
        lossless = "compress/mode=0" in text
        if lossless and source.endswith(RASTER_SUFFIXES) and not source.endswith(
            KEEP_LOSSLESS_SUFFIXES
        ):
            text = _set_param(text, "compress/mode", "1")
            text = _set_param(text, "compress/lossy_quality", LOSSY_QUALITY)
            lossy += 1
        elif "compress/mode=2" in text or "compress/mode=4" in text:
            text = _set_param(text, "compress/mode", "4")
            text = _set_param(text, "compress/rdo_quality_loss", BASIS_RDO_QUALITY_LOSS)
            basis += 1
        if text != original:
            path.write_text(text, encoding="utf-8", newline="\n")
    print(
        "Web textures: %d lossless -> lossy WebP, %d Basis Universal with RDO, %d size-limited"
        % (lossy, basis, limited)
    )


if __name__ == "__main__":
    main()
