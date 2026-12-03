"""Pad the HUD arc bars so each arc's centre sits in the middle of a square canvas.

TextureProgressBar clips a radial fill wrongly when its pivot is far from the texture
centre (the ends of the arc get cut off), so the HUD draws these padded copies instead
of the source art. Run again whenever a source bar changes:

    python tools/art/center_hud_bars.py
"""

from pathlib import Path

from PIL import Image

HUD_DIR = Path(__file__).resolve().parents[2] / "assets" / "ui" / "hud"
# Circle centre of each arc, in source pixels (least-squares fit of its two edges).
ARC_CENTRES = {
    "Health_Bar": (97.1, 392.6),
    "Stamina_Bar": (395.7, 215.2),
    "Chaos_Bar": (512.8, 501.1),
}


def main() -> None:
    for name, (centre_x, centre_y) in ARC_CENTRES.items():
        source = Image.open(HUD_DIR / f"{name}.png").convert("RGBA")
        half = round(
            max(centre_x, source.width - centre_x, centre_y, source.height - centre_y)
        ) + 1
        offset = (round(half - centre_x), round(half - centre_y))
        canvas = Image.new("RGBA", (half * 2, half * 2))
        canvas.paste(source, offset)
        canvas.save(HUD_DIR / f"{name}_Centered.png")
        print(f"{name}: side {half * 2}, source offset {offset}")


if __name__ == "__main__":
    main()
