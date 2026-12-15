"""Builds tools/web/loading_shell.html, the Web export's custom HTML shell.

The shell is what players see while the engine downloads, so it cannot read anything from the
.pck. Art, fonts and text from the game are packed into the one HTML file here.

Rebuild after changing the template, the loading art or the quoted translations:
    pip install pillow fonttools
    python tools/web/build_loading_shell.py
"""

import base64
import io
import json
import re
from pathlib import Path

from fontTools import subset
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
TEMPLATE = ROOT / "tools/web/loading_shell.template.html"
OUTPUT = ROOT / "tools/web/loading_shell.html"
CATALOGS = {
    "vi": ROOT / "ui/localization/gameplay_vi.tres",
    "en": ROOT / "ui/localization/gameplay_en.tres",
}
CATALOG_KEYS = {
    "title": "Charting a course",
    "heading": "A sailor's note",
    "departure": "GAME_TEXT_0283",
    "landfall": "GAME_TEXT_0458",
    "downloading": "GAME_TEXT_0215",
    "starting": "GAME_TEXT_0318",
    "ready": "GAME_TEXT_0459",
}
# Only tips a first-time player can use; the full list stays in ui/loading/loading_screen.gd.
TIP_KEYS = [
    "Rest at a safe campfire to save your voyage.",
    "Thunderpike thrusts can pierce a line of enemies.",
    "Keep a backup potion ready before your main bottle runs dry.",
    "Crafted weapons go to your arsenal. Equip them from the Inventory.",
    "Break destructible stones for a chance to gather Pebble.",
]
# Shown only by the Web page, so they have no entry in the game catalogs.
SHELL_TEXT = {
    "vi": {
        "error_title": "Chưa mở được game",
        "error_help": "Hãy tải lại trang. Nếu vẫn lỗi, thử Chrome hoặc Edge bản mới nhất.",
        "reload": "Tải lại",
    },
    "en": {
        "error_title": "The game couldn't start",
        "error_help": "Reload the page. If it still fails, try the latest Chrome or Edge.",
        "reload": "Reload",
    },
}
FONTS = {
    "FoxyBody": "assets/fonts/PatrickHand-Regular.ttf",
    "FoxyTitle": "assets/fonts/ShadowsIntoLight-Regular.ttf",
    "FoxyTitleVi": "assets/fonts/Mansalva-Regular.ttf",
}
SKY_TINT = (161, 163, 194, 255)
WAVE_TINT = (133, 112, 145, 204)
SEA_SCALE = 0.4
WEBP_QUALITY = 78


def data_uri(mime: str, payload: bytes) -> str:
    return f"data:{mime};base64,{base64.b64encode(payload).decode('ascii')}"


def image_uri(image: Image.Image) -> str:
    buffer = io.BytesIO()
    image.save(buffer, "WEBP", quality=WEBP_QUALITY, method=6)
    return data_uri("image/webp", buffer.getvalue())


def load_image(path: str, longest_side: int = 0) -> Image.Image:
    image = Image.open(ROOT / path).convert("RGBA")
    if longest_side and max(image.size) > longest_side:
        image.thumbnail((longest_side, longest_side), Image.LANCZOS)
    return image


def sea_layer(name: str, tint: tuple[int, int, int, int]) -> tuple[str, list[int]]:
    image = load_image(f"assets/spine/main_menu/{name}.png")
    design_size = list(image.size)
    small = image.resize(
        (round(image.width * SEA_SCALE), round(image.height * SEA_SCALE)), Image.LANCZOS
    )
    return image_uri(ImageChops.multiply(small, Image.new("RGBA", small.size, tint))), design_size


def build_art() -> dict:
    art: dict = {"sky": sea_layer("sky", SKY_TINT)[0], "wave_sizes": []}
    for key, name in [("wave_back", "wave_4_back"), ("wave_mid", "wave_2"),
                      ("wave_front", "wave_1")]:
        art[key], design_size = sea_layer(name, WAVE_TINT)
        art["wave_sizes"].append(design_size)
    art["departure"] = image_uri(load_image("assets/ui/loading/departure_island.png", 320))
    art["landfall"] = image_uri(load_image("assets/ui/loading/landfall_island.png", 360))
    art["ship"] = image_uri(load_image("assets/ui/loading/voyage_ship.png", 192))
    art["brush"] = image_uri(
        load_image("assets/ui/silas_shop/PNG/16_item_name_ink_brushstroke.png", 640)
    )
    art["paper"] = image_uri(load_image("assets/ui/HUD_Fox/Weapons/Weapon Skill_Log.png", 900))
    art["spark"] = image_uri(load_image("assets/ui/HUD_Fox/Weapons/Deco_2.png", 48))
    return art


def unescape(quoted: str) -> str:
    escapes = {"n": "\n", "t": "\t"}
    return re.sub(r"\\(.)", lambda match: escapes.get(match[1], match[1]), quoted)


def read_catalog(path: Path) -> dict[str, str]:
    pattern = re.compile(r'^\[&"", &"((?:[^"\\]|\\.)*)"\]: \[&"((?:[^"\\]|\\.)*)"\]', re.M)
    return {
        unescape(key): unescape(value)
        for key, value in pattern.findall(path.read_text(encoding="utf-8"))
    }


def build_strings() -> dict:
    strings = {}
    for locale, path in CATALOGS.items():
        catalog = read_catalog(path)
        entry: dict = {name: catalog[key] for name, key in CATALOG_KEYS.items()}
        entry["tips"] = [catalog.get(key, key) if locale == "en" else catalog[key]
                         for key in TIP_KEYS]
        entry.update(SHELL_TEXT[locale])
        strings[locale] = entry
    return strings


def font_face(family: str, path: str, characters: str) -> str:
    options = subset.Options()
    font = subset.load_font(str(ROOT / path), options)
    subsetter = subset.Subsetter(options)
    subsetter.populate(text=characters)
    subsetter.subset(font)
    buffer = io.BytesIO()
    subset.save_font(font, buffer, options)
    source = data_uri("font/ttf", buffer.getvalue())
    return f'@font-face {{ font-family: {family}; src: url("{source}"); }}'


def main() -> None:
    strings = build_strings()
    printable_ascii = "".join(chr(code) for code in range(32, 127))
    characters = printable_ascii + json.dumps(strings, ensure_ascii=False)
    faces = "\n".join(font_face(family, path, characters) for family, path in FONTS.items())

    page = TEMPLATE.read_text(encoding="utf-8")
    replacements = {
        "/*__FONT_FACES__*/": faces,
        "/*__ART__*/null": json.dumps(build_art()),
        "/*__STRINGS__*/null": json.dumps(strings, ensure_ascii=False),
    }
    for marker, value in replacements.items():
        if page.count(marker) != 1:
            raise SystemExit(f"Template must contain {marker} exactly once.")
        page = page.replace(marker, value)
    OUTPUT.write_text(page, encoding="utf-8", newline="\n")
    print(f"{OUTPUT.relative_to(ROOT)}: {OUTPUT.stat().st_size / 1024:.0f} KiB")


if __name__ == "__main__":
    main()
